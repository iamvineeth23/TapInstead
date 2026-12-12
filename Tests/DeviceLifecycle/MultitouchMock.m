#import "MultitouchMock.h"
#include <stdio.h>
#include <stdlib.h>

static int device;
static int owners;
static enum { idle, registered, running, unregistered } state;

static void check(bool valid, const char *message) {
    if (!valid) {
        fprintf(stderr, "%s\n", message);
        exit(EXIT_FAILURE);
    }
}

static const void *retainDevice(CFAllocatorRef allocator, const void *value) {
    owners++;
    return value;
}

static void releaseDevice(CFAllocatorRef allocator, const void *value) {
    owners--;
}

bool mockDeviceWasReleased(void) {
    return owners == 0 && state == idle;
}

CFMutableArrayRef MTDeviceCreateList(void) {
    check(mockDeviceWasReleased(), "Previous device session was not released");
    CFArrayCallBacks callbacks = {0, retainDevice, releaseDevice, NULL, NULL};
    CFMutableArrayRef list = CFArrayCreateMutable(NULL, 1, &callbacks);
    CFArrayAppendValue(list, &device);
    return list;
}

bool MTDeviceIsBuiltIn(MTDeviceRef ref) {
    return false;
}

void MTRegisterContactFrameCallback(MTDeviceRef ref, MTContactCallbackFunction callback) {
    check(ref == &device && owners == 1 && state == idle, "Expected an owned device at registration");
    state = registered;
}

void MTDeviceStart(MTDeviceRef ref, int mode) {
    check(ref == &device && owners == 1 && state == registered, "Expected registration before start");
    state = running;
}

void MTUnregisterContactFrameCallback(MTDeviceRef ref, MTContactCallbackFunction callback) {
    check(ref == &device && owners == 1 && state == running, "Device lost its owner before callback removal");
    state = unregistered;
}

void MTDeviceStop(MTDeviceRef ref) {
    check(ref == &device && owners == 1 && state == unregistered, "Device must remain owned through stop");
    state = idle;
}
