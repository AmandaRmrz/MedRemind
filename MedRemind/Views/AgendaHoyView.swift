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
    
    @State private var logToUndo: DoseLog?
    @State private var showUndoConfirmation = false
    
    var body: some View {
        NavigationStack {
            contentView
                .navigationTitle("Hola, \(authVM.currentUser?.name ?? "Usuario")")
                .alert("Aviso", isPresented: $medVM.showAlert) {
                    Button("OK", role: .cancel) { }
                } message: {
                    Text(medVM.alertMessage)
                }
                .alert("Deshacer registro", isPresented: $showUndoConfirmation) {
                    Button("Cancelar", role: .cancel) { }
                    Button("Sí, deshacer", role: .destructive) {
                        if let log = logToUndo {
                            medVM.deleteDoseLog(log)
                        }
                    }
                } message: {
                    Text("¿Deseas anular este registro de \(logToUndo?.medicationName ?? "esta dosis")? Volverá a aparecer como pendiente.")
                }
        }
    }
    
    @ViewBuilder
    private var contentView: some View {
        if medVM.isLoading {
            ProgressView("Cargando agenda...")
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if medVM.pendingTodayMedications.isEmpty && medVM.todayHandledLogs.isEmpty && medVM.upcomingAppointments.isEmpty {
            ContentUnavailableView(
                "Sin pendientes para hoy",
                systemImage: "checkmark.seal",
                description: Text("No tienes medicamentos ni citas médicas programadas.")
            )
        } else {
            List {
                //SECCION OPCIONAL: PROXIMAS CITAS MEDICAS
                if !medVM.upcomingAppointments.isEmpty {
                    Section {
                        ForEach(medVM.upcomingAppointments.prefix(3)) { appt in
                            UpcomingAppointmentRow(appt: appt, medVM: medVM)
                        }
                    } header: {
                        Text("Próximas citas médicas")
                            .font(.headline)
                            .foregroundStyle(.primary)
                    }
                }
                
                //APARTADO 1: AUN DEBES TOMAR
                Section {
                    if medVM.pendingTodayMedications.isEmpty {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(.green)
                            Text("¡Ya gestionaste todas tus dosis de hoy!")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 4)
                    } else {
                        ForEach(medVM.pendingTodayMedications) { med in
                            PendingMedicationRow(med: med, medVM: medVM)
                        }
                    }
                } header: {
                    Text("Aún debes tomar")
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                
                //APARTADO 2: GESTIONADAS HOY (TOMADAS Y OMITIDAS)
                Section {
                    if medVM.todayHandledLogs.isEmpty {
                        Text("Aún no has tomado ni omitido ninguna pastilla hoy.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(medVM.todayHandledLogs) { log in
                            HandledLogRow(log: log) {
                                logToUndo = log
                                showUndoConfirmation = true
                            }
                        }
                        .onDelete { indexSet in
                            if let firstIndex = indexSet.first {
                                logToUndo = medVM.todayHandledLogs[firstIndex]
                                showUndoConfirmation = true
                            }
                        }
                    }
                } header: {
                    Text("Gestionadas hoy")
                        .font(.headline)
                        .foregroundStyle(.primary)
                } footer: {
                    if !medVM.todayHandledLogs.isEmpty {
                        Text("Si marcaste una toma u omisión por error, presiona «Deshacer» para devolverla a pendientes.")
                            .font(.caption2)
                    }
                }
            }
        }
    }
}

struct UpcomingAppointmentRow: View {
    let appt: MedicalAppointment
    @ObservedObject var medVM: MedicationViewModel
    
    var body: some View {
        HStack {
            Image(systemName: "stethoscope.circle.fill")
                .foregroundStyle(.blue)
                .font(.title2)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(appt.title)
                    .font(.headline)
                Text(appt.date.formatted(date: .abbreviated, time: .shortened))
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
                if !appt.location.isEmpty {
                    Text(appt.location)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
            
            Spacer()
            
            Button {
                medVM.updateAppointmentStatus(appt, status: .attended)
            } label: {
                Text("Asistida")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.green.opacity(0.15))
                    .foregroundStyle(.green)
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}

struct PendingMedicationRow: View {
    let med: Medication
    @ObservedObject var medVM: MedicationViewModel
    
    var body: some View {
        let handledCount = medVM.handledCountToday(for: med)
        
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(med.name)
                            .font(.headline)
                        Text(med.category)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundStyle(.blue)
                            .cornerRadius(6)
                    }
                    Text("\(med.dose) • \(med.scheduleSummary)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text("\(handledCount)/\(med.dailyMaxDoses) hoy")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .foregroundStyle(.orange)
                    .cornerRadius(8)
            }
            
            HStack(spacing: 6) {
                Image(systemName: med.scheduleType == .timeOfDay ? "sun.and.horizon.fill" : "clock.badge.exclamationmark")
                    .foregroundStyle(.blue)
                    .font(.caption)
                Text(medVM.scheduleHintText(for: med))
                    .font(.caption.bold())
                    .foregroundStyle(.blue)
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

struct HandledLogRow: View {
    let log: DoseLog
    let onUndo: () -> Void
    
    var isTaken: Bool {
        log.status == .taken
    }
    
    var body: some View {
        HStack {
            Image(systemName: isTaken ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundStyle(isTaken ? .green : .orange)
                .font(.title3)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(log.medicationName)
                    .font(.headline)
                HStack(spacing: 6) {
                    Text(log.status.rawValue)
                        .bold()
                        .foregroundStyle(isTaken ? .green : .orange)
                    Text("•")
                    Text(log.takenAt.formatted(date: .omitted, time: .shortened))
                        .bold()
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button {
                onUndo()
            } label: {
                Label("Deshacer", systemImage: "arrow.uturn.backward.circle")
                    .font(.caption.bold())
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color.red.opacity(0.12))
                    .foregroundStyle(.red)
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}
