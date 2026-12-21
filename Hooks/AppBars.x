// LiquidBars - Liquid Glass bottom bar for Instagram and YouTube.
//
// Both apps draw their bottom bar with custom views instead of UITabBar, so
// the stock UITabBar hook from dylv/liquidass (Hooks/TabBar.x) never touches
// them. This file finds those bars at runtime, strips their stock background
// and drops the very same Liquid Glass pill (LGLiveBackdropView, "TabBar" host
// preset) behind the buttons.
//
// Glass renderer: Shared/* (c) dylv, CC BY-NC 4.0 - see NOTICE.md.

#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>
#import <objc/runtime.h>
#import "../Shared/LGGlassKit.h"
#import "../Shared/LGLiveBackdropView.h"
#import "../Shared/LGSharedSupport.h"

// --- app classes we hook (declared only so Logos can see them) --------------
@interface IGTabBar : UIView
@end
@interface IGTabBarButton : UIButton
@end
@interface YTPivotBarItemView : UIView
@end
@interface YTQTMButton : UIButton
@end

// --- associated-object keys --------------------------------------------------
static const void *kLBItemClassKey  = &kLBItemClassKey;   // on bar: Class of its buttons
static const void *kLBGlassKey      = &kLBGlassKey;       // on bar: LGLiveBackdropView
static const void *kLBVibranceKey   = &kLBVibranceKey;    // on bar: LBVibranceView
static const void *kLBHighlightKey  = &kLBHighlightKey;   // on bar: selected capsule
static const void *kLBStylingKey    = &kLBStylingKey;     // on bar: re-entrancy guard
static const void *kLBStrippedKey   = &kLBStrippedKey;    // on bar: NSHashTable of hidden stock views
static const void *kLBOwnedKey      = &kLBOwnedKey;       // on our own subviews

static const CGFloat kLBPortraitPillHeight  = 64.0;
static const CGFloat kLBLandscapePillHeight = 52.0;
static const CGFloat kLBPortraitHighlight   = 54.0;
static const CGFloat kLBLandscapeHighlight  = 46.0;

#pragma mark - vibrance (same saturation boost the stock Liquid Glass tab bar uses)

@interface LBVibranceView : UIView
- (void)applyFilters;
@end

@implementation LBVibranceView

+ (Class)layerClass {
    return NSClassFromString(@"CABackdropLayer") ?: [CALayer class];
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.userInteractionEnabled = NO;
        self.backgroundColor = [UIColor clearColor];
        self.opaque = NO;
        self.clipsToBounds = YES;
        self.layer.cornerCurve = kCACornerCurveContinuous;
        self.layer.cornerRadius = frame.size.height * 0.5;
        self.layer.masksToBounds = YES;
        [self applyFilters];
    }
    return self;
}

- (void)didMoveToWindow {
    [super didMoveToWindow];
    [self applyFilters];
}

- (void)applyFilters {
    CALayer *layer = self.layer;
    Class backdropCls = NSClassFromString(@"CABackdropLayer");
    if (!backdropCls || ![layer isKindOfClass:backdropCls]) return;

    @try {
        [layer setValue:@NO forKey:@"layerUsesCoreImageFilters"];
        [layer setValue:@YES forKey:@"windowServerAware"];
        [layer setValue:@(1.0) forKey:@"scale"];

        Class filterCls = NSClassFromString(@"CAFilter");
        if (!filterCls) return;
        NSMutableArray *filters = [NSMutableArray array];

        id sat = ((id (*)(Class, SEL, NSString *))objc_msgSend)(
            filterCls, NSSelectorFromString(@"filterWithType:"), @"colorSaturate");
        if (sat) {
            @try { [sat setValue:@(1.85) forKey:@"inputAmount"]; } @catch (...) {}
            [filters addObject:sat];
        }
        id contrast = ((id (*)(Class, SEL, NSString *))objc_msgSend)(
            filterCls, NSSelectorFromString(@"filterWithType:"), @"colorContrast");
        if (contrast) {
            @try { [contrast setValue:@(1.06) forKey:@"inputAmount"]; } @catch (...) {}
            [filters addObject:contrast];
        }
        layer.filters = filters;
    } @catch (NSException *e) {}
}

@end

#pragma mark - helpers

static BOOL LBAllowed(void) {
    return lgHostEnabled(@"TabBar");
}

static BOOL LBIsLandscape(UIView *bar) {
    CGSize s = bar.window.bounds.size;
    return s.width > s.height;
}

static CGFloat LBScale(UIView *bar) {
    CGFloat scale = bar.window.screen.scale;
    if (scale <= 0.0) scale = UIScreen.mainScreen.scale;
    return scale > 0.0 ? scale : 1.0;
}

static CGRect LBPixelAligned(UIView *bar, CGRect r) {
    CGFloat s = LBScale(bar);
    CGFloat x = round(CGRectGetMinX(r) * s) / s;
    CGFloat y = round(CGRectGetMinY(r) * s) / s;
    CGFloat w = round(CGRectGetWidth(r) * s) / s;
    CGFloat h = round(CGRectGetHeight(r) * s) / s;
    return CGRectMake(x, y, w, h);
}

static void LBCollectItems(UIView *root, Class itemClass, NSMutableArray<UIView *> *out, int depth) {
    if (depth > 6) return;
    for (UIView *v in root.subviews) {
        if ([v isKindOfClass:itemClass]) {
            [out addObject:v];
            continue;
        }
        LBCollectItems(v, itemClass, out, depth + 1);
    }
}

static NSUInteger LBCountItems(UIView *root, Class itemClass) {
    NSMutableArray *items = [NSMutableArray array];
    LBCollectItems(root, itemClass, items, 0);
    return items.count;
}

// buttons that are actually visible, left to right
static NSArray<UIView *> *LBVisibleItems(UIView *bar, Class itemClass) {
    NSMutableArray<UIView *> *all = [NSMutableArray array];
    LBCollectItems(bar, itemClass, all, 0);
    NSMutableArray<UIView *> *visible = [NSMutableArray array];
    for (UIView *item in all) {
        if (item.hidden || item.alpha < 0.01) continue;
        if (CGRectIsEmpty(item.bounds)) continue;
        [visible addObject:item];
    }
    [visible sortUsingComparator:^NSComparisonResult(UIView *a, UIView *b) {
        CGFloat ax = CGRectGetMidX([a.superview convertRect:a.frame toView:bar]);
        CGFloat bx = CGRectGetMidX([b.superview convertRect:b.frame toView:bar]);
        if (ax < bx) return NSOrderedAscending;
        if (ax > bx) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    return visible;
}

static BOOL LBItemSelected(UIView *item) {
    if ([item isKindOfClass:UIControl.class]) return ((UIControl *)item).selected;
    // YouTube: YTPivotBarItemView wraps a YTQTMButton in `navigationButton`
    id button = nil;
    @try { button = [item valueForKey:@"navigationButton"]; } @catch (...) {}
    if ([button isKindOfClass:UIControl.class]) return ((UIControl *)button).selected;
    return NO;
}

#pragma mark - stock background removal

// Hides stock backdrop-ish subviews of `container` (blur views, full-width
// backgrounds, hairlines). Never touches anything that holds a bar button.
static void LBStripBackgrounds(UIView *container, UIView *keep, UIView *bar,
                               Class itemClass, NSHashTable *stripped) {
    CGFloat barWidth  = CGRectGetWidth(bar.bounds);
    CGFloat barHeight = CGRectGetHeight(bar.bounds);
    for (UIView *s in container.subviews) {
        if (s == keep || objc_getAssociatedObject(s, kLBOwnedKey)) continue;
        if (s.hidden) continue;
        if (LBCountItems(s, itemClass) > 0) continue;

        CGSize size = s.bounds.size;
        if (size.height > barHeight + 2.0) continue;          // page content, not a background
        BOOL wide = size.width >= barWidth * 0.9;
        BOOL hairline = size.height <= 1.5 && size.width >= barWidth * 0.5;
        BOOL looksLikeBackground =
            [s isKindOfClass:UIVisualEffectView.class] ||
            [s isKindOfClass:UIImageView.class] ||
            CGColorGetAlpha(s.backgroundColor.CGColor) > 0.01;
        if ((wide && looksLikeBackground) || hairline) {
            s.hidden = YES;
            [stripped addObject:s];
        }
    }
}

static void LBClearBackground(UIView *v) {
    if (CGColorGetAlpha(v.backgroundColor.CGColor) > 0.0)
        v.backgroundColor = UIColor.clearColor;
    if (v.layer.shadowOpacity > 0.0) v.layer.shadowOpacity = 0.0;
    if (v.layer.borderWidth > 0.0) v.layer.borderWidth = 0.0;
}

#pragma mark - pill geometry

static CGRect LBPillFrame(UIView *bar, NSArray<UIView *> *items) {
    CGRect u = CGRectNull;
    for (UIView *item in items)
        u = CGRectUnion(u, [item.superview convertRect:item.frame toView:bar]);
    if (CGRectIsNull(u)) return CGRectNull;

    BOOL landscape = LBIsLandscape(bar);
    CGFloat height = landscape ? kLBLandscapePillHeight : kLBPortraitPillHeight;
    CGFloat margin = landscape ? 24.0 : 16.0;
    CGFloat maxWidth = MAX(0.0, CGRectGetWidth(bar.bounds) - margin * 2.0);
    CGFloat width = MIN(maxWidth, CGRectGetWidth(u) + 24.0);
    CGRect r = CGRectMake(CGRectGetMidX(u) - width * 0.5,
                          CGRectGetMidY(u) - height * 0.5,
                          width, height);
    return LBPixelAligned(bar, r);
}

#pragma mark - styling

static void LBRemoveInjection(UIView *bar) {
    const void *keys[] = { kLBGlassKey, kLBVibranceKey, kLBHighlightKey };
    for (size_t i = 0; i < sizeof(keys) / sizeof(keys[0]); i++) {
        UIView *v = objc_getAssociatedObject(bar, keys[i]);
        if (v) {
            [v removeFromSuperview];
            objc_setAssociatedObject(bar, keys[i], nil, OBJC_ASSOCIATION_ASSIGN);
        }
    }
    NSHashTable *stripped = objc_getAssociatedObject(bar, kLBStrippedKey);
    for (UIView *v in stripped.allObjects) v.hidden = NO;
    [stripped removeAllObjects];
}

static void LBUpdateHighlight(UIView *bar, NSArray<UIView *> *items, CGRect pill, BOOL animated) {
    UIView *highlight = objc_getAssociatedObject(bar, kLBHighlightKey);
    UIView *glass = objc_getAssociatedObject(bar, kLBGlassKey);

    UIView *selected = nil;
    for (UIView *item in items) {
        if (LBItemSelected(item)) { selected = item; break; }
    }
    if (!selected) {
        highlight.hidden = YES;
        return;
    }

    BOOL created = NO;
    if (!highlight) {
        highlight = [[UIView alloc] initWithFrame:CGRectZero];
        highlight.userInteractionEnabled = NO;
        highlight.layer.masksToBounds = YES;
        highlight.layer.cornerCurve = kCACornerCurveContinuous;
        objc_setAssociatedObject(highlight, kLBOwnedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(bar, kLBHighlightKey, highlight, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        created = YES;
    }
    if (highlight.superview != bar) {
        if (glass.superview == bar) [bar insertSubview:highlight aboveSubview:glass];
        else [bar insertSubview:highlight atIndex:0];
    }

    BOOL landscape = LBIsLandscape(bar);
    CGFloat h = landscape ? kLBLandscapeHighlight : kLBPortraitHighlight;
    CGRect f = [selected.superview convertRect:selected.frame toView:bar];
    CGRect bounds = CGRectMake(0, 0, MIN(CGRectGetWidth(f), CGRectGetWidth(pill)), h);
    CGPoint center = CGPointMake(CGRectGetMidX(f), CGRectGetMidY(pill));
    BOOL dark = bar.traitCollection.userInterfaceStyle == UIUserInterfaceStyleDark;
    highlight.backgroundColor = [UIColor colorWithWhite:dark ? 1.0 : 0.0 alpha:dark ? 0.10 : 0.06];
    highlight.layer.cornerRadius = h * 0.5;

    void (^apply)(void) = ^{
        highlight.bounds = bounds;
        highlight.center = center;
    };
    BOOL needsMove = !CGRectEqualToRect(highlight.bounds, bounds) ||
                     !CGPointEqualToPoint(highlight.center, center);
    if (needsMove) {
        if (animated && !created && !highlight.hidden && bar.window) {
            [UIView animateWithDuration:0.32 delay:0
                 usingSpringWithDamping:0.82 initialSpringVelocity:0.0
                                options:UIViewAnimationOptionBeginFromCurrentState |
                                        UIViewAnimationOptionAllowUserInteraction
                             animations:apply completion:nil];
        } else {
            apply();
        }
    }
    highlight.hidden = NO;
}

static void LBStyleBar(UIView *bar, BOOL animatedSelection) {
    if (!bar.window) return;
    Class itemClass = objc_getAssociatedObject(bar, kLBItemClassKey);
    if (!itemClass) return;

    if (!LBAllowed()) {
        LBRemoveInjection(bar);
        return;
    }
    if ([objc_getAssociatedObject(bar, kLBStylingKey) boolValue]) return;
    objc_setAssociatedObject(bar, kLBStylingKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);

    NSArray<UIView *> *items = LBVisibleItems(bar, itemClass);
    CGRect pill = items.count >= 2 ? LBPillFrame(bar, items) : CGRectNull;
    if (CGRectIsNull(pill) || CGRectIsEmpty(pill)) {
        objc_setAssociatedObject(bar, kLBStylingKey, nil, OBJC_ASSOCIATION_ASSIGN);
        return;
    }

    // 1. let the pill overhang the stock bar bounds
    if (bar.clipsToBounds) bar.clipsToBounds = NO;
    if (bar.layer.masksToBounds) bar.layer.masksToBounds = NO;

    // 2. transparent bar: clear it, and strip stock backgrounds on the way up
    NSHashTable *stripped = objc_getAssociatedObject(bar, kLBStrippedKey);
    if (!stripped) {
        stripped = [NSHashTable weakObjectsHashTable];
        objc_setAssociatedObject(bar, kLBStrippedKey, stripped, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    LBClearBackground(bar);
    LBStripBackgrounds(bar, nil, bar, itemClass, stripped);
    UIView *child = bar;
    CGFloat barHeight = CGRectGetHeight(bar.bounds);
    for (int level = 0; level < 3; level++) {
        UIView *parent = child.superview;
        if (!parent || [parent isKindOfClass:UIWindow.class]) break;
        if (CGRectGetHeight(parent.bounds) > barHeight + 2.0) break;   // reached real content
        LBClearBackground(parent);
        LBStripBackgrounds(parent, child, bar, itemClass, stripped);
        child = parent;
    }

    // 3. vibrance + glass pill, same stack as the stock Liquid Glass tab bar
    LBVibranceView *vibrance = objc_getAssociatedObject(bar, kLBVibranceKey);
    if (!vibrance) {
        vibrance = [[LBVibranceView alloc] initWithFrame:pill];
        objc_setAssociatedObject(vibrance, kLBOwnedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(bar, kLBVibranceKey, vibrance, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    LGLiveBackdropView *glass = objc_getAssociatedObject(bar, kLBGlassKey);
    BOOL newGlass = NO;
    if (!glass) {
        glass = LGCreateRegisteredGlass(pill, nil, @"TabBar");
        if (glass) {
            glass.userInteractionEnabled = NO;
            objc_setAssociatedObject(glass, kLBOwnedKey, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            objc_setAssociatedObject(bar, kLBGlassKey, glass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            newGlass = YES;
        }
    }

    // z-order: [vibrance][glass][highlight][buttons...]
    if (vibrance.superview != bar || bar.subviews.firstObject != vibrance)
        [bar insertSubview:vibrance atIndex:0];
    if (glass && (glass.superview != bar || [bar.subviews indexOfObject:glass] != 1))
        [bar insertSubview:glass aboveSubview:vibrance];

    CGFloat radius = CGRectGetHeight(pill) * 0.5;
    if (!CGRectEqualToRect(vibrance.frame, pill) && CGAffineTransformIsIdentity(vibrance.transform)) {
        vibrance.frame = pill;
        vibrance.layer.cornerRadius = radius;
        [vibrance applyFilters];
    }
    if (glass) {
        if (!CGRectEqualToRect(glass.frame, pill) && CGAffineTransformIsIdentity(glass.transform)) {
            [CATransaction begin];
            [CATransaction setDisableActions:YES];
            glass.frame = pill;
            [glass.layer setNeedsDisplay];
            [CATransaction commit];
            [glass applyFilters];
            __weak LGLiveBackdropView *weakGlass = glass;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 300 * NSEC_PER_MSEC),
                           dispatch_get_main_queue(), ^{
                LGLiveBackdropView *g = weakGlass;
                if (!g.window) return;
                [g.layer setNeedsDisplay];
                [g applyFilters];
            });
        }
        if (fabs(glass.layer.cornerRadius - radius) > 0.01) glass.layer.cornerRadius = radius;
        glass.layer.cornerCurve = kCACornerCurveContinuous;
        glass.layer.masksToBounds = YES;

        if (newGlass) {
            // the filter only attaches once the layer is on screen and backboardd is ready
            __weak LGLiveBackdropView *weakGlass = glass;
            for (NSNumber *delay in @[ @1.0, @2.5, @5.0, @8.0 ]) {
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW,
                                             (int64_t)(delay.doubleValue * NSEC_PER_SEC)),
                               dispatch_get_main_queue(), ^{
                    [weakGlass applyFilters];
                });
            }
        }
    }

    // 4. selected-tab capsule
    LBUpdateHighlight(bar, items, pill, animatedSelection);

    objc_setAssociatedObject(bar, kLBStylingKey, nil, OBJC_ASSOCIATION_ASSIGN);
}

#pragma mark - bar discovery

// nearest ancestor that is marked as one of our bars
static UIView *LBMarkedBarForView(UIView *v) {
    for (UIView *cur = v; cur; cur = cur.superview)
        if (objc_getAssociatedObject(cur, kLBItemClassKey)) return cur;
    return nil;
}

// lowest ancestor that contains at least two buttons of `itemClass`
static UIView *LBDiscoverBar(UIView *item, Class itemClass) {
    for (UIView *v = item.superview; v && ![v isKindOfClass:UIWindow.class]; v = v.superview) {
        if (CGRectGetHeight(v.bounds) > 200.0) return nil;     // too tall to be a bar
        if (LBCountItems(v, itemClass) >= 2) return v;
    }
    return nil;
}

static void LBMarkBar(UIView *bar, Class itemClass) {
    if (!bar || !itemClass) return;
    if (objc_getAssociatedObject(bar, kLBItemClassKey)) return;
    objc_setAssociatedObject(bar, kLBItemClassKey, itemClass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    LGLog(@"[LiquidBars] bar found: %@ (items: %@)", NSStringFromClass(bar.class),
          NSStringFromClass(itemClass));
}

static void LBItemMoved(UIView *item, Class itemClass) {
    if (!item.window) return;
    __weak UIView *weakItem = item;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *it = weakItem;
        if (!it.window) return;
        UIView *bar = LBMarkedBarForView(it);
        if (!bar) {
            bar = LBDiscoverBar(it, itemClass);
            LBMarkBar(bar, itemClass);
        }
        if (bar) LBStyleBar(bar, NO);
    });
}

static void LBItemLaidOut(UIView *item) {
    UIView *bar = LBMarkedBarForView(item);
    if (bar) LBStyleBar(bar, NO);
}

static void LBSelectionChanged(UIView *item) {
    UIView *bar = LBMarkedBarForView(item);
    if (!bar) return;
    dispatch_async(dispatch_get_main_queue(), ^{ LBStyleBar(bar, YES); });
}

static void LBRefreshAll(UIView *view) {
    if (objc_getAssociatedObject(view, kLBItemClassKey)) LBStyleBar(view, NO);
    for (UIView *sub in view.subviews) LBRefreshAll(sub);
}

#pragma mark - Instagram

%group LBInstagram

// IGTabBar is the bottom bar container, IGTabBarButton its buttons
%hook IGTabBar

- (void)didMoveToWindow {
    %orig;
    if (self.window) {
        LBMarkBar(self, NSClassFromString(@"IGTabBarButton"));
        LBStyleBar(self, NO);
    }
}

- (void)layoutSubviews {
    %orig;
    LBStyleBar(self, NO);
}

%end

%hook IGTabBarButton

- (void)didMoveToWindow {
    %orig;
    LBItemMoved(self, NSClassFromString(@"IGTabBarButton"));
}

- (void)layoutSubviews {
    %orig;
    LBItemLaidOut(self);
}

- (void)setSelected:(BOOL)selected {
    %orig;
    LBSelectionChanged(self);
}

%end

%end

#pragma mark - YouTube

%group LBYouTube

// YouTube's bar class name is not public, so the bar is found through its
// buttons (YTPivotBarItemView): lowest ancestor holding two or more of them.
%hook YTPivotBarItemView

- (void)didMoveToWindow {
    %orig;
    LBItemMoved(self, NSClassFromString(@"YTPivotBarItemView"));
}

- (void)layoutSubviews {
    %orig;
    LBItemLaidOut(self);
}

%end

%hook YTQTMButton

- (void)setSelected:(BOOL)selected {
    %orig;
    LBSelectionChanged(self);
}

%end

%end

#pragma mark - init

%ctor {
    NSString *bundleID = NSBundle.mainBundle.bundleIdentifier ?: @"";
    if ([bundleID isEqualToString:@"com.burbn.instagram"]) {
        %init(LBInstagram);
    } else if ([bundleID isEqualToString:@"com.google.ios.youtube"]) {
        %init(LBYouTube);
    } else {
        return;
    }

    lgObservePreferenceReload(^{
        dispatch_async(dispatch_get_main_queue(), ^{
            for (UIWindow *window in UIApplication.sharedApplication.windows)
                LBRefreshAll(window);
        });
    });
}
