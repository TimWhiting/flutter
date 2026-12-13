// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Adds methods that the engine calls unconditionally, but that UIKit gained
// after iOS 9. class_addMethod does nothing when the class already has the
// method, so on newer systems the real implementations stay in place.

#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#pragma clang diagnostic ignored "-Wunguarded-availability"
#pragma clang diagnostic ignored "-Wunguarded-availability-new"
#pragma clang diagnostic ignored "-Wdeprecated-declarations"

// Stands in for UIWindowScene. iOS 9 apps have one scene at most: the app.
@interface FlutterIos9WindowScene : NSObject
@end

@implementation FlutterIos9WindowScene
- (UIScreen*)screen {
  return UIScreen.mainScreen;
}
- (UIInterfaceOrientation)interfaceOrientation {
  return UIApplication.sharedApplication.statusBarOrientation;
}
- (UISceneActivationState)activationState {
  switch (UIApplication.sharedApplication.applicationState) {
    case UIApplicationStateActive:
      return UISceneActivationStateForegroundActive;
    case UIApplicationStateInactive:
      return UISceneActivationStateForegroundInactive;
    case UIApplicationStateBackground:
      return UISceneActivationStateBackground;
  }
}
- (UIWindow*)keyWindow {
  return UIApplication.sharedApplication.keyWindow;
}
- (id)delegate {
  return nil;
}
@end

namespace {

void Add(Class cls, SEL name, id block) {
  // Type encodings are only used by reflection, which nothing does here.
  class_addMethod(cls, name, imp_implementationWithBlock(block), "@@:");
}

id LocaleValue(NSLocale* locale, NSString* key) {
  return [locale objectForKey:key];
}

__attribute__((constructor)) void AddMissingMethods() {
  if (@available(iOS 14.0, *)) {
    return;
  }

  static FlutterIos9WindowScene* scene = [[FlutterIos9WindowScene alloc] init];
  Add([UIWindow class], @selector(windowScene), ^id(id) {
    return scene;
  });
  Add([UIApplication class], @selector(supportsMultipleScenes), ^BOOL(id) {
    return NO;
  });
  Add([UIApplication class], @selector(connectedScenes), ^id(id) {
    return [NSSet set];
  });
  Add([UIApplication class], @selector(openURL:options:completionHandler:),
      ^(UIApplication* app, NSURL* url, NSDictionary*, void (^completion)(BOOL)) {
        BOOL opened = [app openURL:url];
        if (completion) {
          dispatch_async(dispatch_get_main_queue(), ^{
            completion(opened);
          });
        }
      });

  // The status bar is the only inset on these devices.
  Add([UIView class], @selector(safeAreaInsets), ^UIEdgeInsets(UIView* view) {
    UIApplication* app = UIApplication.sharedApplication;
    if (!view.window || app.statusBarHidden) {
      return UIEdgeInsetsZero;
    }
    CGRect bar = [view convertRect:[view.window convertRect:app.statusBarFrame fromWindow:nil]
                          fromView:nil];
    CGRect overlap = CGRectIntersection(bar, view.bounds);
    return CGRectIsNull(overlap) ? UIEdgeInsetsZero
                                 : UIEdgeInsetsMake(CGRectGetMaxY(overlap), 0, 0, 0);
  });
  Add([UIView class], @selector(addInteraction:), ^(id, id){
  });
  Add([UIView class], @selector(removeInteraction:), ^(id, id){
  });
  Add([UIScrollView class], @selector(setContentInsetAdjustmentBehavior:), ^(id, NSInteger){
  });
  Add([CALayer class], @selector(setCornerCurve:), ^(id, id){
  });
  Add([UIViewController class], @selector(setNeedsUpdateOfHomeIndicatorAutoHidden), ^(id){
  });

  Add([UITraitCollection class], @selector(displayGamut), ^NSInteger(id) {
    return UIDisplayGamutSRGB;
  });
  Add([UITraitCollection class], @selector(userInterfaceStyle), ^NSInteger(id) {
    return UIUserInterfaceStyleLight;
  });
  Add([UITraitCollection class], @selector(accessibilityContrast), ^NSInteger(id) {
    return UIAccessibilityContrastNormal;
  });
  Add(object_getClass([UIColor class]), @selector(systemBackgroundColor), ^id(id) {
    return UIColor.whiteColor;
  });

  Add([UIPasteboard class], @selector(hasStrings), ^BOOL(UIPasteboard* pasteboard) {
    return [pasteboard containsPasteboardTypes:UIPasteboardTypeListString];
  });
  Add([NSProcessInfo class], @selector(isiOSAppOnMac), ^BOOL(id) {
    return NO;
  });
  Add([NSLocale class], @selector(languageCode), ^id(NSLocale* locale) {
    return LocaleValue(locale, NSLocaleLanguageCode);
  });
  Add([NSLocale class], @selector(countryCode), ^id(NSLocale* locale) {
    return LocaleValue(locale, NSLocaleCountryCode);
  });
  Add([NSLocale class], @selector(scriptCode), ^id(NSLocale* locale) {
    return LocaleValue(locale, NSLocaleScriptCode);
  });
}

}  // namespace
