//
//  HistorialView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import SwiftUI

struct HistoryView: View {
    @ObservedObject var authVM: AuthViewModel
    @ObservedObject var medVM: MedicationViewModel
    @State private var selectedFilter = "Todos"
    
    let filters = ["Todos", "Tomada", "Omitida"]
    
    var filteredLogs: [DoseLog] {
        if selectedFilter == "Todos" {
            return medVM.doseLogs
        }
        return medVM.doseLogs.filter { $0.status.rawValue == selectedFilter }
    }
    
    var body: some View {
        NavigationStack {
            VStack {
                Picker("Filtrar por estado", selection: $selectedFilter) {
                    ForEach(filters, id: \.self) { filter in
                        Text(filter).tag(filter)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                if filteredLogs.isEmpty {
                    ContentUnavailableView(
                        "Sin registros",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("Aún no hay tomas registradas en esta categoría.")
                    )
                } else {
                    List(filteredLogs) { log in
                        HStack {
                            Image(systemName: log.status == .taken ? "checkmark.circle.fill" : "xmark.circle.fill")
                                .foregroundStyle(log.status == .taken ? .green : .orange)
                                .font(.title3)
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text(log.medicationName)
                                    .font(.headline)
                                Text(log.takenAt.formatted(date: .abbreviated, time: .shortened))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            Spacer()
                            
                            Text(log.status.rawValue)
                                .font(.caption.bold())
                                .foregroundStyle(log.status == .taken ? .green : .orange)
                        }
                    }
                }
            }
            .navigationTitle("Historial")
            .toolbar {
                Button("Salir", role: .destructive) {
                    medVM.stopListening()
                    authVM.signOut()
                }
            }
        }
    }
}
