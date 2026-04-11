//
//  Cycle_PathApp.swift
//  Cycle Path
//
//  Created by ByteDance on 11/04/2026.
//

import SwiftUI

@main
struct Cycle_PathApp: App {
    @State private var profileStore = UserProfileStore()
    @State private var stravaService = StravaService(
        clientID: Secrets.stravaClientID,
        clientSecret: Secrets.stravaClientSecret
    )

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(profileStore)
                .environment(stravaService)
        }
    }
}
