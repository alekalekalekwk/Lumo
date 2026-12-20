#include "CMultitouch.h"
#include <dlfcn.h>

static CFArrayRef (*createList)(void);
static bool (*isBuiltIn)(MTDeviceRef);
static void (*registerCallback)(MTDeviceRef, MTFrameCallback);
static void (*unregisterCallback)(MTDeviceRef, MTFrameCallback);
static int32_t (*startDevice)(MTDeviceRef, int32_t);
static int32_t (*stopDevice)(MTDeviceRef);

static CFArrayRef devices;
static MTFrameCallback activeCallback;

bool LumoMTLoad(void) {
    void *lib = dlopen("/System/Library/PrivateFrameworks/MultitouchSupport.framework/MultitouchSupport", RTLD_NOW);
    if (!lib) return false;
    createList = dlsym(lib, "MTDeviceCreateList");
    isBuiltIn = dlsym(lib, "MTDeviceIsBuiltIn");
    registerCallback = dlsym(lib, "MTRegisterContactFrameCallback");
    unregisterCallback = dlsym(lib, "MTUnregisterContactFrameCallback");
    startDevice = dlsym(lib, "MTDeviceStart");
    stopDevice = dlsym(lib, "MTDeviceStop");
    return createList && isBuiltIn && registerCallback && unregisterCallback && startDevice && stopDevice;
}

int LumoMTStart(MTFrameCallback callback) {
    if (!createList || devices) return 0;
    devices = createList();
    if (!devices) return 0;
    activeCallback = callback;
    int started = 0;
    for (CFIndex i = 0; i < CFArrayGetCount(devices); i++) {
        MTDeviceRef device = (MTDeviceRef)CFArrayGetValueAtIndex(devices, i);
        if (!isBuiltIn(device)) continue;
        registerCallback(device, callback);
        if (startDevice(device, 0) == 0) started++;
    }
    return started;
}

void LumoMTStop(void) {
    if (!devices) return;
    for (CFIndex i = 0; i < CFArrayGetCount(devices); i++) {
        MTDeviceRef device = (MTDeviceRef)CFArrayGetValueAtIndex(devices, i);
        if (!isBuiltIn(device)) continue;
        unregisterCallback(device, activeCallback);
        stopDevice(device);
    }
    CFRelease(devices);
    devices = NULL;
}
