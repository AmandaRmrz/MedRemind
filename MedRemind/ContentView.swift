//
//  ContentView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var authVM = AuthViewModel()
    
    var body: some View {
        if let user = authVM.userSession {
            VStack(spacing: 16) {
                Text("¡Sesión iniciada!")
                    .font(.title2.bold())
                Text("UID: \(user.uid)")
                    .font(.caption)
                Button("Cerrar sesión") {
                    authVM.signOut()
                }
                .buttonStyle(.borderedProminent)
            }
        } else {
            AuthView(authVM: authVM)
        }
    }
}
