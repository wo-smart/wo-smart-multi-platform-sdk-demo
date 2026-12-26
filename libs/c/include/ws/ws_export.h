#ifndef WS_EXPORT_H
#define WS_EXPORT_H

#if defined(_WIN32) || defined(__CYGWIN__)
  #if defined(WS_BUILDING_SHARED)
    #define WS_API __declspec(dllexport)
  #elif defined(WS_USING_SHARED)
    #define WS_API __declspec(dllimport)
  #else
    #define WS_API
  #endif
#elif defined(__GNUC__) || defined(__clang__)
  #define WS_API __attribute__((visibility("default")))
#else
  #define WS_API
#endif

#endif /* WS_EXPORT_H */
