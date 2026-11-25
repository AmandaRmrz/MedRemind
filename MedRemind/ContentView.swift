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
    
    private var testUserId: String {
        authVM.userSession?.uid ?? "usuario_prueba_123"
    }
    
    var body: some View {
        Group {
            //1. Probar Agenda de Hoy:
            TodayScheduleView(authVM: authVM, medVM: medVM)
            
            //2. Probar Lista y Formulario de Tratamientos:
            //MedicationListView(userId: testUserId, medVM: medVM)
            
            //3. Probar Historial:
            //HistoryView(authVM: authVM, medVM: medVM)
        }
        .onAppear {
            medVM.startListening(userId: testUserId)
        }
    }
}
