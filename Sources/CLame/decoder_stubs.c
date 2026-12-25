#include "CLame.h"

hip_t hip_decode_init(void) { return 0; }
int hip_decode_exit(hip_t decoder) { return 0; }
int hip_decode1_unclipped(hip_t decoder, unsigned char *mp3, size_t size, float left[], float right[]) { return -1; }
void hip_set_errorf(hip_t decoder, lame_report_function report) {}
void hip_set_debugf(hip_t decoder, lame_report_function report) {}
void hip_set_msgf(hip_t decoder, lame_report_function report) {}
