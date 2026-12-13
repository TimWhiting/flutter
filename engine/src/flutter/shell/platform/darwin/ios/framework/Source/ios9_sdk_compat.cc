// Copyright 2013 The Flutter Authors. All rights reserved.
// Use of this source code is governed by a BSD-style license that can be
// found in the LICENSE file.

// Stand-ins for system constants and functions added after iOS 9. Nothing on
// iOS 9 sends these notifications or reads these keys, but the engine loads the
// values, which would crash if the symbols were missing.

#include <CoreFoundation/CoreFoundation.h>

#define EXPORT extern "C" __attribute__((visibility("hidden")))
#define STRING(name) EXPORT const CFStringRef name; const CFStringRef name = CFSTR(#name)

STRING(NSProcessInfoThermalStateDidChangeNotification);
STRING(UIAccessibilityOnOffSwitchLabelsDidChangeNotification);
STRING(UIAccessibilitySpeechAttributeQueueAnnouncement);
STRING(UIAccessibilitySpeechAttributeSpellOut);
STRING(UIAccessibilityVideoAutoplayStatusDidChangeNotification);
STRING(UIAccessibilityVoiceOverStatusDidChangeNotification);
STRING(UIApplicationOpenURLOptionsEventAttributionKey);
STRING(UISceneDidActivateNotification);
STRING(UISceneDidDisconnectNotification);
STRING(UISceneDidEnterBackgroundNotification);
STRING(UISceneWillConnectNotification);
STRING(UISceneWillDeactivateNotification);
STRING(UISceneWillEnterForegroundNotification);
STRING(UITextContentTypeAddressCity);
STRING(UITextContentTypeAddressCityAndState);
STRING(UITextContentTypeAddressState);
STRING(UITextContentTypeCountryName);
STRING(UITextContentTypeCreditCardNumber);
STRING(UITextContentTypeEmailAddress);
STRING(UITextContentTypeFamilyName);
STRING(UITextContentTypeFullStreetAddress);
STRING(UITextContentTypeGivenName);
STRING(UITextContentTypeJobTitle);
STRING(UITextContentTypeLocation);
STRING(UITextContentTypeMiddleName);
STRING(UITextContentTypeName);
STRING(UITextContentTypeNamePrefix);
STRING(UITextContentTypeNameSuffix);
STRING(UITextContentTypeNewPassword);
STRING(UITextContentTypeNickname);
STRING(UITextContentTypeOneTimeCode);
STRING(UITextContentTypeOrganizationName);
STRING(UITextContentTypePassword);
STRING(UITextContentTypePostalCode);
STRING(UITextContentTypeStreetAddressLine1);
STRING(UITextContentTypeStreetAddressLine2);
STRING(UITextContentTypeSublocality);
STRING(UITextContentTypeTelephoneNumber);
STRING(UITextContentTypeUsername);
STRING(kCACornerCurveCircular);
STRING(kCACornerCurveContinuous);
STRING(kCTFontVariationAxesAttribute);

EXPORT signed char UIAccessibilityIsVideoAutoplayEnabled() {
  return 1;
}

EXPORT signed char UIAccessibilityIsOnOffSwitchLabelsEnabled() {
  return 0;
}
