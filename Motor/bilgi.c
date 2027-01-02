#include "bilgi.h"
#include <libavcodec/avcodec.h>
#include <libavformat/avformat.h>
#include <libavutil/channel_layout.h>
#include <libavutil/display.h>
#include <libavutil/dovi_meta.h>
#include <libavutil/pixdesc.h>
#include <math.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

typedef struct { char *s; size_t n, yer; } Metin;

static void ekle(Metin *m, const char *s) {
  size_t k = strlen(s);
  if (m->n + k + 1 > m->yer) { char *y = realloc(m->s, (m->yer = (m->n + k + 1) * 2)); if (!y) return; m->s = y; }
  memcpy(m->s + m->n, s, k + 1); m->n += k;
}
static void satir(Metin *m, const char *ad, const char *bicim, ...) {
  char b[512]; va_list l; va_start(l, bicim); vsnprintf(b, sizeof b, bicim, l); va_end(l);
  if (!b[0]) return;
  for (char *c = b; *c; c++) if (*c == '\n' || *c == '\r' || *c == '\t') *c = ' ';
  ekle(m, ad); ekle(m, "\t"); ekle(m, b); ekle(m, "\n");
}
// A number as it is written in Turkish, without needless zeros
static const char *say(char *b, double d, int hane) {
  snprintf(b, 40, "%.*f", hane, d);
  if (strchr(b, '.')) { char *e = b + strlen(b) - 1; while (*e == '0') *e-- = 0; if (*e == '.') *e = 0; }
  for (char *c = b; *c; c++) if (*c == '.') *c = ',';
  return b;
}
static void hiz(Metin *m, const char *ad, int64_t bit, int yaklasik) {
  char b[40]; if (bit <= 0) return;
  if (bit >= 1000000) satir(m, ad, "%s%s Mb/sn", yaklasik ? "≈ " : "", say(b, bit / 1e6, 2)); else satir(m, ad, "%s%s kb/sn", yaklasik ? "≈ " : "", say(b, bit / 1e3, 0));
}
static void sure(Metin *m, const char *ad, double s) {
  if (!(s > 0) || s > 1e8) return;
  long t = lrint(s); char b[40];
  if (s < 60) satir(m, ad, "%s sn", say(b, s, 2)); else if (t < 3600) satir(m, ad, "%ld:%02ld", t / 60, t % 60); else satir(m, ad, "%ld:%02ld:%02ld", t / 3600, t / 60 % 60, t % 60);
}
static const char *etiket(AVDictionary *d, const char *k) { AVDictionaryEntry *e = av_dict_get(d, k, NULL, 0); return e && e->value[0] ? e->value : NULL; }
static int64_t akis_hizi(AVStream *s) {
  if (s->codecpar->bit_rate > 0) return s->codecpar->bit_rate;
  const char *b = etiket(s->metadata, "BPS"); if (!b) b = etiket(s->metadata, "BPS-eng");
  return b ? atoll(b) : 0;
}
static const char *kodek(enum AVCodecID id) {
  switch (id) {
    case AV_CODEC_ID_H264: return "H.264 (AVC)"; case AV_CODEC_ID_HEVC: return "H.265 (HEVC)"; case AV_CODEC_ID_AV1: return "AV1"; case AV_CODEC_ID_VP9: return "VP9"; case AV_CODEC_ID_VP8: return "VP8";
    case AV_CODEC_ID_MPEG4: return "MPEG-4 (Xvid, DivX)"; case AV_CODEC_ID_MPEG2VIDEO: return "MPEG-2"; case AV_CODEC_ID_PRORES: return "ProRes"; case AV_CODEC_ID_AAC: return "AAC"; case AV_CODEC_ID_MP3: return "MP3";
    case AV_CODEC_ID_AC3: return "Dolby Digital (AC-3)"; case AV_CODEC_ID_EAC3: return "Dolby Digital Plus (E-AC-3)"; case AV_CODEC_ID_TRUEHD: return "Dolby TrueHD"; case AV_CODEC_ID_DTS: return "DTS"; case AV_CODEC_ID_FLAC: return "FLAC";
    case AV_CODEC_ID_ALAC: return "Apple Lossless (ALAC)"; case AV_CODEC_ID_OPUS: return "Opus"; case AV_CODEC_ID_VORBIS: return "Vorbis"; case AV_CODEC_ID_SUBRIP: return "SRT"; case AV_CODEC_ID_ASS: return "ASS";
    case AV_CODEC_ID_HDMV_PGS_SUBTITLE: return "PGS (Blu-ray)"; case AV_CODEC_ID_DVD_SUBTITLE: return "VobSub (DVD)"; case AV_CODEC_ID_MOV_TEXT: return "MP4 metni"; case AV_CODEC_ID_WEBVTT: return "WebVTT"; case AV_CODEC_ID_NONE: return "bilinmiyor";
    default: { const AVCodecDescriptor *d = avcodec_descriptor_get(id); return d ? (d->long_name ? d->long_name : d->name) : "bilinmiyor"; }
  }
}
static void dil(Metin *m, AVStream *s) {
  const char *d = etiket(s->metadata, "language"), *t = etiket(s->metadata, "title");
  if (d && strcmp(d, "und")) satir(m, "Dil", "%s", d);
  if (t) satir(m, "Başlık", "%s", t);
}

char *medya_bilgi(const char *yol) {
  AVFormatContext *f = NULL; Metin m = {0}; char b[40], c[40];
  av_log_set_level(AV_LOG_QUIET);
  if (avformat_open_input(&f, yol, NULL, NULL) < 0) return NULL;
  if (avformat_find_stream_info(f, NULL) < 0) { avformat_close_input(&f); return NULL; }
  int say_[4] = {0}, no[4] = {0}, bilinmeyen = 0; int64_t bilinen = 0, toplam = f->bit_rate;
  for (unsigned i = 0; i < f->nb_streams; i++) {
    AVStream *s = f->streams[i]; enum AVMediaType t = s->codecpar->codec_type;
    if (s->disposition & AV_DISPOSITION_ATTACHED_PIC) continue;
    if (t == AVMEDIA_TYPE_VIDEO) say_[0]++; else if (t == AVMEDIA_TYPE_AUDIO) say_[1]++; else { if (t == AVMEDIA_TYPE_SUBTITLE) say_[2]++; continue; }
    int64_t h = akis_hizi(s); if (h > 0) bilinen += h; else bilinmeyen++;
  }
  ekle(&m, "# Genel\n");
  const char *ad = f->iformat->name; const char *marka = etiket(f->metadata, "major_brand");
  if (strstr(ad, "matroska")) { const char *u = strrchr(yol, '.'); ad = u && !strcasecmp(u, ".webm") ? "WebM" : "Matroska (MKV)"; }
  else if (strstr(ad, "mov")) ad = marka && !strncmp(marka, "qt", 2) ? "QuickTime (MOV)" : marka && !strncmp(marka, "M4A", 3) ? "MPEG-4 ses (M4A)" : marka && !strncmp(marka, "3g", 2) ? "3GP" : marka ? "MPEG-4 (MP4)" : "QuickTime (MOV)";
  else if (f->iformat->long_name) ad = f->iformat->long_name;
  satir(&m, "Biçim", "%s", ad);
  if (f->duration != AV_NOPTS_VALUE) sure(&m, "Süre", f->duration / (double)AV_TIME_BASE);
  int64_t boy = f->pb ? avio_size(f->pb) : 0;
  if (boy > 0) { double d = boy; const char *br[] = {"bayt", "KB", "MB", "GB", "TB"}; int i = 0; while (d >= 1000 && i < 4) { d /= 1000; i++; } satir(&m, "Büyüklük", "%s %s", say(b, d, i < 2 ? 0 : i == 2 ? 1 : 2), br[i]); }
  hiz(&m, "Toplam bit hızı", toplam, 0);
  const char *en_ = etiket(f->metadata, "encoder"); if (en_) satir(&m, "Yazan program", "%s", en_);
  if (f->nb_chapters) satir(&m, "Bölümler", "%u", f->nb_chapters);

  for (int tur = 0; tur < 3; tur++) for (unsigned i = 0; i < f->nb_streams; i++) {
    AVStream *s = f->streams[i]; AVCodecParameters *p = s->codecpar;
    if (s->disposition & AV_DISPOSITION_ATTACHED_PIC || p->codec_type != (tur == 0 ? AVMEDIA_TYPE_VIDEO : tur == 1 ? AVMEDIA_TYPE_AUDIO : AVMEDIA_TYPE_SUBTITLE)) continue;
    const char *bas = tur == 0 ? "Video" : tur == 1 ? "Ses" : "Altyazı"; char k[64];
    if (say_[tur] > 1) snprintf(k, sizeof k, "# %s %d\n", bas, ++no[tur]); else snprintf(k, sizeof k, "# %s\n", bas);
    ekle(&m, k);
    satir(&m, "Codec", "%s", kodek(p->codec_id));
    const char *pr = p->profile >= 0 ? avcodec_profile_name(p->codec_id, p->profile) : NULL;
    int64_t h = akis_hizi(s); int yakin = 0;
    if (h <= 0 && tur < 2 && bilinmeyen == 1 && toplam > bilinen) { h = toplam - bilinen; yakin = 1; }
    if (tur == 0) {
      if (pr && p->level > 0 && p->codec_id == AV_CODEC_ID_H264) satir(&m, "Profil", "%s, %s", pr, say(b, p->level / 10.0, 1));
      else if (pr && p->level > 0 && p->codec_id == AV_CODEC_ID_HEVC) satir(&m, "Profil", "%s, %s", pr, say(b, p->level / 30.0, 1));
      else if (pr) satir(&m, "Profil", "%s", pr);
      satir(&m, "Çözünürlük", "%d × %d", p->width, p->height);
      AVRational o = av_guess_sample_aspect_ratio(f, s, NULL), g; if (!o.num) o = (AVRational){1, 1};
      if (p->width > 0 && p->height > 0) {
        av_reduce(&g.num, &g.den, (int64_t)p->width * o.num, (int64_t)p->height * o.den, 1 << 30);
        const int bilinenler[][2] = {{16, 9}, {4, 3}, {9, 16}, {3, 4}, {1, 1}, {21, 9}, {3, 2}, {2, 3}, {4, 5}, {5, 4}}; double r = g.num / (double)g.den; int bulundu = 0;
        for (int q = 0; q < 10 && !bulundu; q++) if (fabs(r / (bilinenler[q][0] / (double)bilinenler[q][1]) - 1) < 0.006) { satir(&m, "En boy oranı", "%d:%d", bilinenler[q][0], bilinenler[q][1]); bulundu = 1; }
        if (!bulundu) satir(&m, "En boy oranı", "%s:1", say(b, r, 2));
        if (o.num != o.den) satir(&m, "Piksel oranı", "%d:%d", o.num, o.den);
      }
      AVRational q = s->avg_frame_rate.num ? s->avg_frame_rate : s->r_frame_rate;
      if (q.num && q.den) satir(&m, "Kare hızı", "%s kare/sn", say(b, av_q2d(q), 3));
      hiz(&m, "Bit hızı", h, yakin);
      const AVPixFmtDescriptor *x = av_pix_fmt_desc_get(p->format);
      if (x) { satir(&m, "Renk derinliği", "%d bit", x->comp[0].depth);
        if (!(x->flags & AV_PIX_FMT_FLAG_RGB) && x->nb_components >= 3) satir(&m, "Renk örnekleme", "%s", x->log2_chroma_w == 0 ? "4:4:4" : x->log2_chroma_w == 2 ? "4:1:1" : x->log2_chroma_h == 0 ? "4:2:2" : "4:2:0"); }
      if (p->color_primaries != AVCOL_PRI_UNSPECIFIED && av_color_primaries_name(p->color_primaries)) { const char *n = av_color_primaries_name(p->color_primaries); satir(&m, "Renk alanı", "%s", !strcmp(n, "bt709") ? "BT.709" : !strcmp(n, "bt2020") ? "BT.2020" : !strcmp(n, "smpte432") ? "Display P3" : !strcmp(n, "bt470bg") ? "BT.601 (PAL)" : !strcmp(n, "smpte170m") ? "BT.601 (NTSC)" : n); }
      const AVPacketSideData *dv = av_packet_side_data_get(p->coded_side_data, p->nb_coded_side_data, AV_PKT_DATA_DOVI_CONF);
      const char *hdr = p->color_trc == AVCOL_TRC_SMPTE2084 ? "HDR10" : p->color_trc == AVCOL_TRC_ARIB_STD_B67 ? "HLG" : NULL;
      if (dv) satir(&m, "HDR", "Dolby Vision, profil %d%s%s", ((AVDOVIDecoderConfigurationRecord *)dv->data)->dv_profile, hdr ? " · " : "", hdr ? hdr : ""); else satir(&m, "HDR", "%s", hdr ? hdr : "Yok");
      if (p->field_order > AV_FIELD_PROGRESSIVE) satir(&m, "Tarama", "Geçmeli (interlaced)"); else if (p->field_order == AV_FIELD_PROGRESSIVE) satir(&m, "Tarama", "Progresif");
      const AVPacketSideData *dm = av_packet_side_data_get(p->coded_side_data, p->nb_coded_side_data, AV_PKT_DATA_DISPLAYMATRIX);
      if (dm && dm->size >= 36) { double a = -av_display_rotation_get((int32_t *)dm->data); if (!isnan(a) && lrint(a) % 360) satir(&m, "Döndürme", "%ld°", (lrint(a) % 360 + 360) % 360); }
    } else if (tur == 1) {
      if (pr) satir(&m, "Profil", "%s", pr);
      if (p->sample_rate) satir(&m, "Örnekleme hızı", "%s kHz", say(b, p->sample_rate / 1000.0, 2));
      int n = p->ch_layout.nb_channels; char y[64] = "";
      av_channel_layout_describe(&p->ch_layout, y, sizeof y);
      if (n == 1) satir(&m, "Kanallar", "1 (mono)"); else if (n == 2) satir(&m, "Kanallar", "2 (stereo)"); else if (n > 2) satir(&m, "Kanallar", strstr(y, "channels") ? "%d" : "%d (%s)", n, y);
      hiz(&m, "Bit hızı", h, yakin);
      int d = p->bits_per_raw_sample ? p->bits_per_raw_sample : av_get_exact_bits_per_sample(p->codec_id);
      if (d >= 8 && (p->codec_id == AV_CODEC_ID_FLAC || p->codec_id == AV_CODEC_ID_ALAC || p->codec_id == AV_CODEC_ID_TRUEHD || av_get_exact_bits_per_sample(p->codec_id) >= 8)) satir(&m, "Bit derinliği", "%d bit", d);
    }
    dil(&m, s);
    if (tur == 2 && s->disposition & AV_DISPOSITION_FORCED) satir(&m, "Zorunlu", "Evet");
  }
  (void)c;
  int bos = !say_[0] && !say_[1];
  avformat_close_input(&f);
  if (bos) { free(m.s); return NULL; }
  return m.s;
}
