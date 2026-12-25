#include "film.h"
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/channel_layout.h>
#include <libavutil/display.h>
#include <libavutil/hwcontext.h>
#include <libavutil/imgutils.h>
#include <libavutil/opt.h>
#include <libavutil/pixdesc.h>
#include <libswresample/swresample.h>
#include <libswscale/swscale.h>
#include <math.h>
#include <pthread.h>

struct Film {
  AVFormatContext *b;
  AVCodecContext *v, *s;
  int vi, si, bitti, vbos, sbos;
  struct SwsContext *cev;
  SwrContext *ses;
  AVPacket *paket;
  AVFrame *kare;
  double bas, sonv, sons;
  int hiz, kanal;
};

static enum AVPixelFormat sec(AVCodecContext *c, const enum AVPixelFormat *l) {
#ifdef __APPLE__
  if (c->hw_device_ctx) for (const enum AVPixelFormat *p = l; *p != AV_PIX_FMT_NONE; p++) if (*p == AV_PIX_FMT_VIDEOTOOLBOX) return *p;
#endif
  for (; *l != AV_PIX_FMT_NONE; l++) if (!(av_pix_fmt_desc_get(*l)->flags & AV_PIX_FMT_FLAG_HWACCEL)) return *l;
  return AV_PIX_FMT_NONE;
}

static AVCodecContext *cozucu(AVFormatContext *b, int i, int hizli) {
  AVCodecParameters *p = b->streams[i]->codecpar;
  const AVCodec *k = NULL;
  AVBufferRef *aygit = NULL;
#ifdef __APPLE__
  // Only for those the graphics chip knows. Others, such as H.263, would show nothing at all.
  if (hizli && (p->codec_id == AV_CODEC_ID_H264 || p->codec_id == AV_CODEC_ID_HEVC || p->codec_id == AV_CODEC_ID_VP9)) av_hwdevice_ctx_create(&aygit, AV_HWDEVICE_TYPE_VIDEOTOOLBOX, NULL, NULL, 0);
#endif
  // The own AV1 decoder only works with a graphics chip that knows it. dav1d always does.
  if (p->codec_id == AV_CODEC_ID_AV1) k = avcodec_find_decoder_by_name("libdav1d");
  if (!k) k = avcodec_find_decoder(p->codec_id);
  AVCodecContext *c = k ? avcodec_alloc_context3(k) : NULL;
  if (c && avcodec_parameters_to_context(c, p) >= 0) {
    c->pkt_timebase = b->streams[i]->time_base;
    c->thread_count = 0;
    c->get_format = sec;
    if (aygit) c->hw_device_ctx = av_buffer_ref(aygit);
    if (avcodec_open2(c, k, NULL) >= 0) { av_buffer_unref(&aygit); return c; }
  }
  avcodec_free_context(&c);
  av_buffer_unref(&aygit);
  return NULL;
}

void film_kapat(Film *f) {
  if (!f) return;
  avcodec_free_context(&f->v);
  avcodec_free_context(&f->s);
  avformat_close_input(&f->b);
  sws_freeContext(f->cev);
  swr_free(&f->ses);
  av_packet_free(&f->paket);
  av_frame_free(&f->kare);
  free(f);
}

Film *film_ac(const char *yol, int sesli, int hizli, FilmBilgi *g) {
  av_log_set_level(AV_LOG_QUIET);
  memset(g, 0, sizeof *g);
  Film *f = calloc(1, sizeof *f);
  f->vi = f->si = -1;
  f->paket = av_packet_alloc();
  f->kare = av_frame_alloc();
  if (avformat_open_input(&f->b, yol, NULL, NULL) < 0 || avformat_find_stream_info(f->b, NULL) < 0) { film_kapat(f); return NULL; }
  // Cover pictures count as a stream too, but they are not the film.
  for (unsigned i = 0; i < f->b->nb_streams; i++) if (f->b->streams[i]->disposition & AV_DISPOSITION_ATTACHED_PIC) f->b->streams[i]->discard = AVDISCARD_ALL;
  f->vi = av_find_best_stream(f->b, AVMEDIA_TYPE_VIDEO, -1, -1, NULL, 0);
  if (f->vi >= 0 && f->b->streams[f->vi]->disposition & AV_DISPOSITION_ATTACHED_PIC) f->vi = -1;
  if (f->vi >= 0 && !(f->v = cozucu(f->b, f->vi, hizli))) f->vi = -1;
  if (sesli) f->si = av_find_best_stream(f->b, AVMEDIA_TYPE_AUDIO, -1, f->vi, NULL, 0);
  if (f->si >= 0 && !(f->s = cozucu(f->b, f->si, 0))) f->si = -1;
  if (f->vi < 0 && f->si < 0) { film_kapat(f); return NULL; }
  for (int i = 0; i < (int)f->b->nb_streams; i++) if (i != f->vi && i != f->si) f->b->streams[i]->discard = AVDISCARD_ALL;
  f->bas = f->b->start_time != AV_NOPTS_VALUE ? f->b->start_time / (double)AV_TIME_BASE : 0;
  g->sure = f->b->duration > 0 ? f->b->duration / (double)AV_TIME_BASE : 0;
  if (f->v) {
    AVStream *a = f->b->streams[f->vi];
    AVRational o = av_guess_sample_aspect_ratio(f->b, a, NULL);
    g->video = 1;
    g->en = f->v->width;
    g->boy = f->v->height;
    if (o.num > 0 && o.den > 0) { if (o.num > o.den) g->en = (int)lrint(g->en * av_q2d(o)); else g->boy = (int)lrint(g->boy / av_q2d(o)); }
    const AVPacketSideData *y = av_packet_side_data_get(a->codecpar->coded_side_data, a->codecpar->nb_coded_side_data, AV_PKT_DATA_DISPLAYMATRIX);
    if (y && y->size >= 36) { double d = av_display_rotation_get((const int32_t *)y->data); if (!isnan(d)) g->don = ((int)lrint(-d / 90) * 90 % 360 + 360) % 360; }
  }
  if (f->s) {
    f->hiz = f->s->sample_rate > 0 ? f->s->sample_rate : 48000;
    f->kanal = f->s->ch_layout.nb_channels == 1 ? 1 : 2;
    g->ses = 1; g->hiz = f->hiz; g->kanal = f->kanal;
  }
  snprintf(g->kodek, sizeof g->kodek, "%s/%s", f->v ? f->v->codec->name : "-", f->s ? f->s->codec->name : "-");
  return f;
}

#ifdef __APPLE__
static void renkler(CVPixelBufferRef r, AVFrame *k) {
  int hd = k->height >= 720;
  CFStringRef m = k->colorspace == AVCOL_SPC_BT2020_NCL ? kCVImageBufferYCbCrMatrix_ITU_R_2020 : k->colorspace == AVCOL_SPC_BT709 || (k->colorspace == AVCOL_SPC_UNSPECIFIED && hd) ? kCVImageBufferYCbCrMatrix_ITU_R_709_2 : kCVImageBufferYCbCrMatrix_ITU_R_601_4;
  CFStringRef p = k->color_primaries == AVCOL_PRI_BT2020 ? kCVImageBufferColorPrimaries_ITU_R_2020 : kCVImageBufferColorPrimaries_ITU_R_709_2;
  CFStringRef t = k->color_trc == AVCOL_TRC_SMPTE2084 ? kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ : k->color_trc == AVCOL_TRC_ARIB_STD_B67 ? kCVImageBufferTransferFunction_ITU_R_2100_HLG : kCVImageBufferTransferFunction_ITU_R_709_2;
  CVBufferSetAttachment(r, kCVImageBufferYCbCrMatrixKey, m, kCVAttachmentMode_ShouldPropagate);
  CVBufferSetAttachment(r, kCVImageBufferColorPrimariesKey, p, kCVAttachmentMode_ShouldPropagate);
  CVBufferSetAttachment(r, kCVImageBufferTransferFunctionKey, t, kCVAttachmentMode_ShouldPropagate);
}

static CVPixelBufferRef resme(Film *f, AVFrame *k) {
  CVPixelBufferRef r = NULL;
  if (k->format == AV_PIX_FMT_VIDEOTOOLBOX) { r = CVPixelBufferRetain((CVPixelBufferRef)k->data[3]); renkler(r, k); return r; }
  int on = av_pix_fmt_desc_get(k->format)->comp[0].depth > 8;
  const void *a[] = {kCVPixelBufferIOSurfacePropertiesKey};
  CFDictionaryRef bos = CFDictionaryCreate(NULL, NULL, NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  const void *d[] = {bos};
  CFDictionaryRef o = CFDictionaryCreate(NULL, a, d, 1, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  CVReturn h = CVPixelBufferCreate(NULL, k->width & ~1, k->height & ~1, on ? kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, o, &r);
  CFRelease(o); CFRelease(bos);
  if (h != kCVReturnSuccess) return NULL;
  enum AVPixelFormat hedef = on ? AV_PIX_FMT_P010 : AV_PIX_FMT_NV12;
  f->cev = sws_getCachedContext(f->cev, k->width & ~1, k->height & ~1, k->format, k->width & ~1, k->height & ~1, hedef, SWS_FAST_BILINEAR, NULL, NULL, NULL);
  if (!f->cev) { CVPixelBufferRelease(r); return NULL; }
  int cs = k->colorspace == AVCOL_SPC_BT2020_NCL ? SWS_CS_BT2020 : k->colorspace == AVCOL_SPC_BT709 || (k->colorspace == AVCOL_SPC_UNSPECIFIED && k->height >= 720) ? SWS_CS_ITU709 : SWS_CS_ITU601;
  sws_setColorspaceDetails(f->cev, sws_getCoefficients(cs), k->color_range == AVCOL_RANGE_JPEG, sws_getCoefficients(cs), 0, 0, 1 << 16, 1 << 16);
  CVPixelBufferLockBaseAddress(r, 0);
  uint8_t *y[4] = {CVPixelBufferGetBaseAddressOfPlane(r, 0), CVPixelBufferGetBaseAddressOfPlane(r, 1)};
  int g[4] = {(int)CVPixelBufferGetBytesPerRowOfPlane(r, 0), (int)CVPixelBufferGetBytesPerRowOfPlane(r, 1)};
  sws_scale(f->cev, (const uint8_t *const *)k->data, k->linesize, 0, k->height & ~1, y, g);
  CVPixelBufferUnlockBaseAddress(r, 0);
  renkler(r, k);
  return r;
}
#else
static uint8_t *resme(Film *f, AVFrame *k) { (void)f; (void)k; return calloc(1, 1); }
#endif

// The next decoded picture or sound, still as FFmpeg gives it. 1 picture, 2 sound, 0 the end
static int coz(Film *f) {
  for (int hata = 0;;) {
    if (f->v && !f->vbos) { int r = avcodec_receive_frame(f->v, f->kare); if (r >= 0) return 1; if (r == AVERROR_EOF) f->vbos = 1; }
    if (f->s && !f->sbos) { int r = avcodec_receive_frame(f->s, f->kare); if (r >= 0) return 2; if (r == AVERROR_EOF) f->sbos = 1; }
    if ((!f->v || f->vbos) && (!f->s || f->sbos)) return 0;
    if (f->bitti) { if (++hata > 1000) return 0; continue; }
    int r = av_read_frame(f->b, f->paket);
    if (r == AVERROR(EAGAIN) && ++hata < 1000) continue;
    if (r < 0) {
      f->bitti = 1;
      if (f->v) avcodec_send_packet(f->v, NULL);
      if (f->s) avcodec_send_packet(f->s, NULL);
      continue;
    }
    // Broken pieces are left out.
    if (f->paket->stream_index == f->vi && f->v) avcodec_send_packet(f->v, f->paket);
    else if (f->paket->stream_index == f->si && f->s) avcodec_send_packet(f->s, f->paket);
    av_packet_unref(f->paket);
  }
}

static double zamani(Film *f, int i, double *son, double adim) {
  int64_t t = f->kare->best_effort_timestamp;
  double z = t == AV_NOPTS_VALUE ? *son : t * av_q2d(f->b->streams[i]->time_base) - f->bas;
  *son = z + adim;
  return z;
}

void film_oku(Film *f, FilmParca *p) {
  memset(p, 0, sizeof *p);
  for (;;) {
    int t = coz(f);
    if (t == 0) return;
    if (t == 1) {
      AVRational h = av_guess_frame_rate(f->b, f->b->streams[f->vi], NULL);
      p->zaman = zamani(f, f->vi, &f->sonv, h.num > 0 ? av_q2d(av_inv_q(h)) : 0.04);
      p->kare = resme(f, f->kare);
      av_frame_unref(f->kare);
      if (!p->kare) continue;
      p->tur = 1;
      return;
    }
    AVFrame *k = f->kare;
    p->zaman = zamani(f, f->si, &f->sons, k->nb_samples / (double)f->hiz);
    if (!f->ses) {
      AVChannelLayout h;
      av_channel_layout_default(&h, f->kanal);
      if (swr_alloc_set_opts2(&f->ses, &h, AV_SAMPLE_FMT_FLT, f->hiz, &k->ch_layout, k->format, k->sample_rate, 0, NULL) < 0 || swr_init(f->ses) < 0) { swr_free(&f->ses); av_frame_unref(k); continue; }
    }
    int cok = swr_get_out_samples(f->ses, k->nb_samples);
    if (cok <= 0) { av_frame_unref(k); continue; }
    p->ses = malloc((size_t)cok * f->kanal * sizeof(float));
    uint8_t *y[1] = {(uint8_t *)p->ses};
    // The sound may change in the middle of a film, then the converter is made anew with the next piece.
    p->adet = swr_convert(f->ses, y, cok, (const uint8_t **)k->extended_data, k->nb_samples);
    if (p->adet < 0) swr_free(&f->ses);
    av_frame_unref(k);
    if (p->adet <= 0) { free(p->ses); p->ses = NULL; continue; }
    p->tur = 2;
    return;
  }
}

int film_git(Film *f, double z) {
  int64_t h = (int64_t)((z + f->bas) * AV_TIME_BASE);
  int r = avformat_seek_file(f->b, -1, INT64_MIN, h, h, 0);
  // Before the first picture there is nothing in some files. Then the first one after it, or the very beginning of the file.
  if (r < 0) r = avformat_seek_file(f->b, -1, INT64_MIN, h, INT64_MAX, 0);
  if (r < 0) r = av_seek_frame(f->b, -1, h, AVSEEK_FLAG_BACKWARD | AVSEEK_FLAG_ANY);
  if (r < 0 && z < 1) r = av_seek_frame(f->b, -1, 0, AVSEEK_FLAG_BYTE);
  if (r < 0) return 0;
  if (f->v) avcodec_flush_buffers(f->v);
  if (f->s) avcodec_flush_buffers(f->s);
  swr_free(&f->ses);
  f->bitti = f->vbos = f->sbos = 0;
  f->sonv = f->sons = z;
  return 1;
}

// How much there is to see: nearly nothing in a black or white picture
static double doluluk(const uint8_t *p, int n) {
  double t = 0, k = 0;
  for (int i = 0; i < n; i++) { double y = p[4 * i] * .11 + p[4 * i + 1] * .59 + p[4 * i + 2] * .3; t += y; k += y * y; }
  t /= n;
  return sqrt(fmax(0, k / n - t * t));
}

uint8_t *film_resim(const char *yol, int cok, int *en, int *boy) {
  FilmBilgi g;
  Film *f = film_ac(yol, 0, 0, &g);
  if (!f || !f->v) { film_kapat(f); return NULL; }
  double o = fmin(1, cok / (double)(g.en > g.boy ? g.en : g.boy));
  int w = (int)fmax(1, lrint(g.en * o)), h = (int)fmax(1, lrint(g.boy * o));
  uint8_t *iyi = NULL;
  double puan = -1;
  const double yer[] = {0.1, 0.25, 0.5};
  for (int i = 0; i < 3 && puan < 18; i++) {
    if (g.sure > 2) film_git(f, g.sure * yer[i]); else if (i) break;
    int t = coz(f);
    if (t != 1) { if (i || !film_git(f, 0) || coz(f) != 1) continue; }
    AVFrame *k = f->kare;
    f->cev = sws_getCachedContext(f->cev, k->width, k->height, k->format, w, h, AV_PIX_FMT_BGRA, SWS_AREA | SWS_ACCURATE_RND, NULL, NULL, NULL);
    if (f->cev) {
      int cs = k->colorspace == AVCOL_SPC_BT2020_NCL ? SWS_CS_BT2020 : k->colorspace == AVCOL_SPC_BT709 || (k->colorspace == AVCOL_SPC_UNSPECIFIED && k->height >= 720) ? SWS_CS_ITU709 : SWS_CS_ITU601;
      sws_setColorspaceDetails(f->cev, sws_getCoefficients(cs), k->color_range == AVCOL_RANGE_JPEG, sws_getCoefficients(SWS_CS_DEFAULT), 1, 0, 1 << 16, 1 << 16);
      // Room to spare: the converter may write a little past the end of a line.
      uint8_t *p = av_malloc((size_t)(w * 4 + 64) * h + 64), *y[1] = {p};
      int s[1] = {w * 4 + 64};
      sws_scale(f->cev, (const uint8_t *const *)k->data, k->linesize, 0, k->height, y, s);
      uint8_t *r = malloc((size_t)w * h * 4);
      for (int j = 0; j < h; j++) memcpy(r + (size_t)j * w * 4, p + (size_t)j * s[0], (size_t)w * 4);
      av_free(p);
      double d = doluluk(r, w * h);
      if (d > puan) { free(iyi); iyi = r; puan = d; } else free(r);
    }
    av_frame_unref(k);
  }
  film_kapat(f);
  if (iyi && g.don) {
    int W = g.don == 180 ? w : h, H = g.don == 180 ? h : w;
    uint32_t *a = (uint32_t *)iyi, *b = malloc((size_t)w * h * 4);
    for (int j = 0; j < h; j++) for (int i = 0; i < w; i++) {
      int x = g.don == 90 ? h - 1 - j : g.don == 270 ? j : w - 1 - i, y = g.don == 90 ? i : g.don == 270 ? w - 1 - i : h - 1 - j;
      b[(size_t)y * W + x] = a[(size_t)j * w + i];
    }
    free(iyi);
    iyi = (uint8_t *)b; w = W; h = H;
  }
  *en = w; *boy = h;
  return iyi;
}
