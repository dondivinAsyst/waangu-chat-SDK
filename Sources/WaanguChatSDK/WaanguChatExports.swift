//
//  WaanguChatExports.swift
//  WaanguChatSDK
//
//  `import WaanguChatSDK` is all a host app writes. Chat's public types (`ChatRoute`,
//  `ChatLaunchContext`, `ChatCoordinatorView`, `ChatModule`, `ChatTheme`, ...) are declared in
//  WaanguFeatureChat and re-exported here. A type alias would not be enough: with Swift's member
//  import visibility on (new Xcode projects), `.calls` or `ChatModule.standard` stay unavailable
//  unless the module that declares them is imported, and this re-export is that import.
//

@_exported import WaanguFeatureChat
