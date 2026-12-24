#import <AppKit/AppKit.h>
#import <Foundation/Foundation.h>
#include <pthread.h>
#include <stddef.h>
#include <stdint.h>
#include <string.h>

static pthread_mutex_t g_open_mu = PTHREAD_MUTEX_INITIALIZER;
static NSMutableArray<NSString *> *g_open_queue = nil;
static id g_open_handler = nil;

@interface TaggerOpenEventHandler : NSObject
- (void)handleOpenDocuments:(NSAppleEventDescriptor *)event
             withReplyEvent:(NSAppleEventDescriptor *)reply;
@end

@implementation TaggerOpenEventHandler
- (void)handleOpenDocuments:(NSAppleEventDescriptor *)event
             withReplyEvent:(NSAppleEventDescriptor *)reply {
    (void)reply;
    NSAppleEventDescriptor *list = [event paramDescriptorForKeyword:keyDirectObject];
    if (!list) return;

    NSInteger count = [list numberOfItems];
    NSMutableArray<NSString *> *paths = [NSMutableArray array];

    if (count > 0) {
        for (NSInteger i = 1; i <= count; i++) {
            NSAppleEventDescriptor *item = [list descriptorAtIndex:i];
            NSAppleEventDescriptor *urlDesc = [item coerceToDescriptorType:typeFileURL];
            NSData *data = [urlDesc data];
            if (!data || data.length == 0) continue;
            NSString *urlStr = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (!urlStr) continue;
            NSURL *url = [NSURL URLWithString:urlStr];
            if (url && url.isFileURL && url.path.length > 0) {
                [paths addObject:url.path];
            }
        }
    } else {
        NSAppleEventDescriptor *urlDesc = [list coerceToDescriptorType:typeFileURL];
        NSData *data = [urlDesc data];
        if (data && data.length > 0) {
            NSString *urlStr = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
            if (urlStr) {
                NSURL *url = [NSURL URLWithString:urlStr];
                if (url && url.isFileURL && url.path.length > 0) {
                    [paths addObject:url.path];
                }
            }
        }
    }

    if (paths.count == 0) return;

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
@end

void tagger_os_install_open_handler(void) {
    @autoreleasepool {
        if (g_open_handler) return;
        g_open_handler = [[TaggerOpenEventHandler alloc] init];
        [[NSAppleEventManager sharedAppleEventManager]
            setEventHandler:g_open_handler
                andSelector:@selector(handleOpenDocuments:withReplyEvent:)
              forEventClass:kCoreEventClass
                 andEventID:kAEOpenDocuments];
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
                if (drained == 0) {
                    // Single path larger than buffer; drop to avoid infinite loop.
                    drained++;
                }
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
