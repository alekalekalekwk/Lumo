// Deklarasi untuk MultitouchSupport.framework (private, tidak didokumentasikan Apple).
// Layout struct ini hasil reverse engineering komunitas dan bisa berubah antar versi macOS.
#pragma once
#include <CoreFoundation/CoreFoundation.h>
#include <stdbool.h>
#include <stdint.h>

typedef struct { float x, y; } MTPoint;
typedef struct { MTPoint position, velocity; } MTVector;

typedef struct {
    int32_t frame;
    double timestamp;
    int32_t identifier;   // tetap sama selama satu jari menempel
    int32_t state;        // 4 = menempel
    int32_t fingerID;
    int32_t handID;
    MTVector normalized;  // 0...1, (0,0) = kiri bawah
    float size;
    int32_t unknown1;
    float angle, majorAxis, minorAxis;
    MTVector absolute;
    int32_t unknown2, unknown3;
    float density;
} MTTouch;

_Static_assert(sizeof(MTTouch) == 96, "Layout MTTouch berubah");

typedef void *MTDeviceRef;
typedef void (*MTFrameCallback)(MTDeviceRef device, const MTTouch *touches,
                                int32_t count, double timestamp, int32_t frame);

/// Memuat framework saat runtime. Mengembalikan false kalau framework atau simbolnya hilang.
bool LumoMTLoad(void);
/// Mulai mendengarkan touchpad bawaan. Mengembalikan jumlah device yang berhasil dijalankan.
int LumoMTStart(MTFrameCallback callback);
void LumoMTStop(void);
