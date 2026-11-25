//
//  AgendaHoyView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import SwiftUI

struct TodayScheduleView: View {
    @ObservedObject var authVM: AuthViewModel
    @ObservedObject var medVM: MedicationViewModel
    
    var body: some View {
        NavigationStack {
            VStack {
                if medVM.isLoading {
                    ProgressView("Cargando agenda...")
                        .frame(maxHeight: .infinity)
                } else if medVM.todayMedications.isEmpty {
                    ContentUnavailableView(
                        "Sin tomas para hoy",
                        systemImage: "checkmark.seal",
                        description: Text("No tienes medicamentos activos programados para la fecha de hoy.")
                    )
                } else {
                    List(medVM.todayMedications) { med in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(med.name)
                                        .font(.headline)
                                    Text("\(med.dose) • \(med.frequency)")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(med.status.rawValue)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(Color.green.opacity(0.15))
                                    .foregroundStyle(.green)
                                    .cornerRadius(8)
                            }
                            
                            HStack(spacing: 12) {
                                Button {
                                    medVM.logDose(medication: med, status: .taken)
                                } label: {
                                    Label("Tomada", systemImage: "checkmark.circle.fill")
                                        .font(.subheadline.bold())
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.green)
                                        .foregroundColor(.white)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                                
                                Button {
                                    medVM.logDose(medication: med, status: .skipped)
                                } label: {
                                    Label("Omitir", systemImage: "xmark.circle")
                                        .font(.subheadline)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(Color.orange.opacity(0.15))
                                        .foregroundColor(.orange)
                                        .cornerRadius(8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("Hola, \(authVM.currentUser?.name ?? "Usuario")")
            .alert("Registro de Toma", isPresented: $medVM.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(medVM.alertMessage)
            }
        }
    }
}
