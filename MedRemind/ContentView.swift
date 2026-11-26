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
        Group {
            if let user = authVM.userSession {
                TabView {
                    TodayScheduleView(authVM: authVM, medVM: medVM)
                        .tabItem {
                            Label("Hoy", systemImage: "calendar.badge.clock")
                        }
                    
                    MedicationListView(userId: user.uid, medVM: medVM)
                        .tabItem {
                            Label("Tratamientos", systemImage: "pills.fill")
                        }
                    
                    AppointmentsView(userId: user.uid, medVM: medVM)
                        .tabItem {
                            Label("Citas", systemImage: "stethoscope")
                        }
                    
                    HistoryView(authVM: authVM, medVM: medVM)
                        .tabItem {
                            Label("Historial", systemImage: "list.bullet.clipboard")
                        }
                }
                .onAppear {
                    medVM.startListening(userId: user.uid)
                }
            } else {
                AuthView(authVM: authVM)
            }
        }
    }
}
