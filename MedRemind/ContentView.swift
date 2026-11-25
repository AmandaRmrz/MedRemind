//
//  ContentView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var authVM = AuthViewModel()
    @StateObject private var medVM = MedicationViewModel()
    
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "checkmark.circle.fill")
                .font(.largeTitle)
                .foregroundStyle(.green)
            Text("ViewModels cargados correctamente")
                .font(.headline)
            Text("Sesión actual: \(authVM.userSession?.email ?? "Ninguna")")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
    }
}
