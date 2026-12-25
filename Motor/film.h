// The video engine as the app sees it: open a film, read it piece by piece, jump to a place, or get one picture of it.
#pragma once
#include <stdint.h>
#ifdef __APPLE__
#include <CoreVideo/CoreVideo.h>
#endif

typedef struct Film Film;

typedef struct {
  double sure;           // length in seconds, 0 if not known
  int en, boy;           // size as it is to be shown, before turning
  int don;               // how far to turn it clockwise: 0, 90, 180 or 270
  int video, ses;        // what there is
  int hiz, kanal;        // sound: samples per second and channels (1 or 2)
  char kodek[64];        // for the log
} FilmBilgi;

typedef struct {
  int tur;               // 1 picture, 2 sound, 0 the end, -1 broken
  double zaman;          // in seconds
#ifdef __APPLE__
  CVPixelBufferRef kare; // the picture, to be released by the caller
#else
  uint8_t *kare;
#endif
  float *ses;            // the sound, left and right in turn, to be freed by the caller
  int adet;              // how many samples per channel
} FilmParca;

// hizli: let the graphics chip decode, if it can
Film *film_ac(const char *yol, int sesli, int hizli, FilmBilgi *bilgi);
void film_oku(Film *f, FilmParca *p);
int film_git(Film *f, double zaman);
void film_kapat(Film *f);
// A picture that says something about the film, as BGRA without gaps, already turned. To be freed by the caller.
uint8_t *film_resim(const char *yol, int en_cok, int *en, int *boy);
