/* Linux UAPI identifiers absent from Ubuntu 24.04 headers. */
#pragma GCC system_header
#include_next <drm/drm_fourcc.h>
#ifndef DRM_FORMAT_BGR161616
#define DRM_FORMAT_BGR161616 fourcc_code('B','G','4','8')
#endif
#ifndef DRM_FORMAT_BGR161616F
#define DRM_FORMAT_BGR161616F fourcc_code('B','G','R','H')
#endif
