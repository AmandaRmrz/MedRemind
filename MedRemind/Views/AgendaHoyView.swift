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
            Group {
                if medVM.isLoading {
                    ProgressView("Cargando agenda...")
                        .frame(maxHeight: .infinity)
                } else if medVM.pendingTodayMedications.isEmpty && medVM.todayTakenLogs.isEmpty {
                    ContentUnavailableView(
                        "Sin tomas para hoy",
                        systemImage: "checkmark.seal",
                        description: Text("No tienes medicamentos activos programados para la fecha de hoy.")
                    )
                } else {
                    List {
                        // APARTADO 1: AÚN DEBES TOMAR
                        Section {
                            if medVM.pendingTodayMedications.isEmpty {
                                HStack {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(.green)
                                    Text("¡Completaste todas tus dosis de hoy!")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding(.vertical, 4)
                            } else {
                                ForEach(medVM.pendingTodayMedications) { med in
                                    let takenCount = medVM.takenCountToday(for: med)
                                    let nextTime = medVM.nextDoseTime(for: med)
                                    
                                    VStack(alignment: .leading, spacing: 10) {
                                        HStack {
                                            VStack(alignment: .leading, spacing: 4) {
                                                HStack {
                                                    Text(med.name)
                                                        .font(.headline)
                                                    Text(med.category.rawValue)
                                                        .font(.caption2.bold())
                                                        .padding(.horizontal, 6)
                                                        .padding(.vertical, 2)
                                                        .background(Color.blue.opacity(0.15))
                                                        .foregroundStyle(.blue)
                                                        .cornerRadius(6)
                                                }
                                                Text("\(med.dose) • Cada \(med.intervalHours) \(med.intervalHours == 1 ? "hr" : "hrs")")
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Text("\(takenCount)/\(med.dailyMaxDoses) hoy")
                                                .font(.caption.bold())
                                                .padding(.horizontal, 8)
                                                .padding(.vertical, 4)
                                                .background(Color.orange.opacity(0.15))
                                                .foregroundStyle(.orange)
                                                .cornerRadius(8)
                                        }
                                        
                                        HStack(spacing: 6) {
                                            Image(systemName: "clock.badge.exclamationmark")
                                                .foregroundStyle(.blue)
                                                .font(.caption)
                                            if let nextTime = nextTime {
                                                Text("Próxima toma: \(nextTime.formatted(date: .omitted, time: .shortened))")
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.blue)
                                            } else {
                                                Text("Primera toma del día pendiente (Tómala ahora)")
                                                    .font(.caption.bold())
                                                    .foregroundStyle(.blue)
                                            }
                                        }
                                        
                                        HStack(spacing: 12) {
                                            Button {
                                                medVM.logDose(medication: med, status: .taken)
                                            } label: {
                                                Label("Tomar dosis", systemImage: "checkmark.circle.fill")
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
                        } header: {
                            Text("Aún debes tomar")
                                .font(.headline)
                                .foregroundStyle(.primary)
                        }
                        
                        // APARTADO 2: YA TOMADAS HOY
                        Section {
                            if medVM.todayTakenLogs.isEmpty {
                                Text("Aún no has tomado ninguna pastilla hoy.")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                            } else {
                                ForEach(medVM.todayTakenLogs) { log in
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                            .font(.title3)
                                        
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(log.medicationName)
                                                .font(.headline)
                                            Text(log.category.rawValue)
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        
                                        Spacer()
                                        
                                        VStack(alignment: .trailing, spacing: 2) {
                                            Text("Tomada")
                                                .font(.caption.bold())
                                                .foregroundStyle(.green)
                                            Text(log.takenAt.formatted(date: .omitted, time: .shortened))
                                                .font(.subheadline.bold())
                                                .foregroundStyle(.primary)
                                        }
                                    }
                                    .padding(.vertical, 2)
                                }
                            }
                        } header: {
                            Text("Ya tomadas hoy")
                                .font(.headline)
                                .foregroundStyle(.primary)
                        }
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
