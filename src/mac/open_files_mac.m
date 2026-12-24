#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <pthread.h>
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

static pthread_mutex_t g_open_mu = PTHREAD_MUTEX_INITIALIZER;
static NSMutableArray<NSString *> *g_open_queue = nil;
static bool g_delegate_patched = false;

static void tagger_enqueue_paths(NSArray<NSString *> *paths) {
    if (!paths || paths.count == 0) return;

    pthread_mutex_lock(&g_open_mu);
    if (!g_open_queue) g_open_queue = [NSMutableArray array];
    [g_open_queue addObjectsFromArray:paths];
    pthread_mutex_unlock(&g_open_mu);

    // Wake Blood's AppKit event loop immediately if already running and bring window forward.
    if (NSApp) {
        [NSApp activateIgnoringOtherApps:YES];
        NSEvent *wake = [NSEvent otherEventWithType:NSEventTypeApplicationDefined
                                           location:NSZeroPoint
                                      modifierFlags:0
                                          timestamp:0
                                       windowNumber:0
                                            context:nil
                                            subtype:0
                                              data1:0
                                              data2:0];
        if (wake) [NSApp postEvent:wake atStart:NO];
    }
}

static void tagger_app_open_urls(id self, SEL _cmd, NSApplication *sender, NSArray<NSURL *> *urls) {
    (void)self;
    (void)_cmd;
    (void)sender;
    if (!urls || urls.count == 0) return;
    NSMutableArray<NSString *> *paths = [NSMutableArray arrayWithCapacity:urls.count];
    for (NSURL *url in urls) {
        if (url && url.isFileURL && url.path.length > 0) {
            [paths addObject:url.path];
        }
    }
    tagger_enqueue_paths(paths);
}

static void tagger_app_open_files(id self, SEL _cmd, NSApplication *sender, NSArray<NSString *> *filenames) {
    (void)self;
    (void)_cmd;
    tagger_enqueue_paths(filenames);
    if (sender) [sender replyToOpenOrPrint:NSApplicationDelegateReplySuccess];
}

static BOOL tagger_app_open_file(id self, SEL _cmd, NSApplication *sender, NSString *filename) {
    (void)self;
    (void)_cmd;
    (void)sender;
    if (filename && filename.length > 0) {
        tagger_enqueue_paths(@[filename]);
        return YES;
    }
    return NO;
}

void tagger_os_install_open_handler(void) {
    @autoreleasepool {
        if (g_delegate_patched) return;
        Class cls = objc_getClass("UiAppDelegate");
        if (!cls && NSApp) {
            id del = [NSApp delegate];
            if (del) cls = [del class];
        }
        if (!cls) return;

        // Attach NSApplicationDelegate file-open methods directly onto Blood's UiAppDelegate
        // BEFORE [NSApp finishLaunching] so AppKit dispatches Finder "Open With" and Dock drops
        // directly here instead of falling through to NSDocumentController.
        class_addMethod(cls, @selector(application:openURLs:), (IMP)tagger_app_open_urls, "v@:@@");
        class_addMethod(cls, @selector(application:openFiles:), (IMP)tagger_app_open_files, "v@:@@");
        class_addMethod(cls, @selector(application:openFile:), (IMP)tagger_app_open_file, "B@:@@");
        g_delegate_patched = true;
    }
}

uint64_t tagger_os_drain_open_paths(uint8_t *buf, size_t cap) {
    if (!buf || cap == 0) return 0;
    @autoreleasepool {
        pthread_mutex_lock(&g_open_mu);
        if (!g_open_queue || g_open_queue.count == 0) {
            pthread_mutex_unlock(&g_open_mu);
            return 0;
        }
        size_t pos = 0;
        NSUInteger drained = 0;
        for (NSString *p in g_open_queue) {
            const char *utf8 = [p UTF8String];
            if (!utf8) { drained++; continue; }
            size_t len = strlen(utf8);
            if (len == 0) { drained++; continue; }
            if (pos + len + 1 > cap) {
                if (drained == 0) drained++;
                break;
            }
            memcpy(buf + pos, utf8, len);
            pos += len;
            buf[pos++] = 0;
            drained++;
        }
        if (drained > 0) {
            [g_open_queue removeObjectsInRange:NSMakeRange(0, drained)];
        }
        pthread_mutex_unlock(&g_open_mu);
        return (uint64_t)pos;
    }
}
