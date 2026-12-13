// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

#ifndef FLUTTER_SHELL_PLATFORM_DARWIN_IOS_FRAMEWORK_SOURCE_IOS9_SDK_COMPAT_H_
#define FLUTTER_SHELL_PLATFORM_DARWIN_IOS_FRAMEWORK_SOURCE_IOS9_SDK_COMPAT_H_

// 32-bit iOS builds use the iOS 14.5 SDK. This declares the newer names the
// engine mentions. They are only reached inside @available checks, which are
// false on any 32-bit device.

#if defined(__OBJC__) && defined(__arm__)

#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>

#if __IPHONE_OS_VERSION_MAX_ALLOWED < 150000

NS_ASSUME_NONNULL_BEGIN

@interface UIWindowScene (Ios15Compat)
@property(nullable, nonatomic, readonly) UIWindow* keyWindow API_AVAILABLE(ios(15.0));
@end

@interface UIResponder (Ios15Compat)
- (void)captureTextFromCamera:(nullable id)sender API_AVAILABLE(ios(15.0));
@end

API_AVAILABLE(ios(16.0))
@protocol UIEditMenuInteractionAnimating <NSObject>
@end

API_AVAILABLE(ios(16.0))
@protocol UIEditMenuInteractionDelegate <NSObject>
@end

API_AVAILABLE(ios(16.0))
@interface UIEditMenuConfiguration : NSObject
+ (instancetype)configurationWithIdentifier:(nullable id<NSCopying>)identifier
                                sourcePoint:(CGPoint)sourcePoint;
@end

API_AVAILABLE(ios(16.0))
@interface UIEditMenuInteraction : NSObject <UIInteraction>
- (instancetype)initWithDelegate:(nullable id<UIEditMenuInteractionDelegate>)delegate;
- (void)presentEditMenuWithConfiguration:(UIEditMenuConfiguration*)configuration;
- (void)dismissMenu;
@end

API_AVAILABLE(ios(16.0))
@interface UIWindowSceneGeometryPreferencesIOS : NSObject
- (instancetype)initWithInterfaceOrientations:(UIInterfaceOrientationMask)orientations;
@end

@interface UIWindowScene (Ios16Compat)
- (void)requestGeometryUpdateWithPreferences:(UIWindowSceneGeometryPreferencesIOS*)preferences
                                errorHandler:(nullable void (^)(NSError* error))errorHandler
    API_AVAILABLE(ios(16.0));
@end

@interface UIViewController (Ios16Compat)
- (void)setNeedsUpdateOfSupportedInterfaceOrientations API_AVAILABLE(ios(16.0));
@end

API_AVAILABLE(ios(26.0))
@interface UIScrollEdgeEffect : NSObject
@property(nonatomic, getter=isHidden) BOOL hidden;
@end

@interface UIScrollView (Ios26Compat)
@property(nonatomic, readonly) UIScrollEdgeEffect* topEdgeEffect API_AVAILABLE(ios(26.0));
@property(nonatomic, readonly) UIScrollEdgeEffect* bottomEdgeEffect API_AVAILABLE(ios(26.0));
@property(nonatomic, readonly) UIScrollEdgeEffect* leftEdgeEffect API_AVAILABLE(ios(26.0));
@property(nonatomic, readonly) UIScrollEdgeEffect* rightEdgeEffect API_AVAILABLE(ios(26.0));
@end

typedef NS_ENUM(NSInteger, UITextInlinePredictionType) {
  UITextInlinePredictionTypeDefault,
  UITextInlinePredictionTypeNo,
  UITextInlinePredictionTypeYes,
} API_AVAILABLE(ios(17.0));

NS_ASSUME_NONNULL_END

#endif  // __IPHONE_OS_VERSION_MAX_ALLOWED < 150000
#endif  // defined(__OBJC__) && defined(__arm__)

#endif  // FLUTTER_SHELL_PLATFORM_DARWIN_IOS_FRAMEWORK_SOURCE_IOS9_SDK_COMPAT_H_
