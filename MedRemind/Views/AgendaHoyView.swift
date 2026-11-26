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
    @State private var showUndoAlert = false
    
    //Obtiene el nombre completo del usuario autenticado
    private var userFullName: String {
        let fullName = authVM.currentUser?.name.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return fullName.isEmpty ? "Usuario" : fullName
    }
    
    var body: some View {
        NavigationStack {
            List {
                //Encabezado personalizado de bienvenida con nombre completo
                Section {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hola, \(userFullName) 👋")
                            .font(.title2.bold())
                            .foregroundStyle(.primary)
                        
                        Text("Tu agenda de hoy")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                    .listRowBackground(Color.clear)
                    .listRowInsets(EdgeInsets(top: 4, leading: 4, bottom: 4, trailing: 4))
                }
                
                //SECCION 1: Solo la 1ra cita médica mas proxima arriba de los medicamentos
                if let nextAppointment = medVM.upcomingAppointments.first {
                    Section("Próxima cita médica") {
                        UpcomingAppointmentRow(appointment: nextAppointment) {
                            medVM.updateAppointmentStatus(nextAppointment, status: .attended)
                        }
                    }
                }
                
                //SECCION 2: Medicamentos del dia
                Section("Aún debes tomar") {
                    if medVM.pendingTodayMedications.isEmpty {
                        ContentUnavailableView(
                            "¡Todo listo por hoy!",
                            systemImage: "checkmark.seal.fill",
                            description: Text("No tienes tomas pendientes en este momento.")
                        )
                    } else {
                        ForEach(medVM.pendingTodayMedications) { med in
                            PendingMedicationRow(
                                medication: med,
                                handledCount: medVM.handledCountToday(for: med),
                                scheduleHint: medVM.scheduleHintText(for: med),
                                onTake: { medVM.logDose(medication: med, status: .taken) },
                                onSkip: { medVM.logDose(medication: med, status: .skipped) }
                            )
                        }
                    }
                }
                
                //SECCION 3: Tomas ya gestionadas hoy (con opcion de Deshacer)
                if !medVM.todayHandledLogs.isEmpty {
                    Section("Gestionadas hoy") {
                        ForEach(medVM.todayHandledLogs) { log in
                            HandledLogRow(log: log) {
                                logToUndo = log
                                showUndoAlert = true
                            }
                        }
                    }
                }
            }
            .navigationTitle("Inicio")
            .navigationBarTitleDisplayMode(.inline)
            .alert("Aviso", isPresented: $medVM.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(medVM.alertMessage)
            }
            .alert("Deshacer registro", isPresented: $showUndoAlert) {
                Button("Cancelar", role: .cancel) { }
                Button("Sí, deshacer", role: .destructive) {
                    if let log = logToUndo {
                        medVM.deleteDoseLog(log)
                    }
                }
            } message: {
                Text("¿Quieres anular esta toma de \(logToUndo?.medicationName ?? "este medicamento") para volver a dejarla pendiente?")
            }
        }
    }
}

//Subvista de Proxima Cita Medica
struct UpcomingAppointmentRow: View {
    let appointment: MedicalAppointment
    let onMarkAttended: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "stethoscope")
                        .foregroundStyle(.purple)
                    Text(appointment.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                Spacer()
                Text("Pendiente")
                    .font(.caption2.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(Color.orange.opacity(0.15))
                    .foregroundStyle(.orange)
                    .cornerRadius(6)
            }
            
            Text(appointment.date.formatted(date: .abbreviated, time: .shortened))
                .font(.caption.bold())
                .foregroundStyle(.secondary)
            
            if !appointment.doctorName.isEmpty || !appointment.location.isEmpty {
                Text("\(appointment.doctorName) \(appointment.location.isEmpty ? "" : "• \(appointment.location)")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Button(action: onMarkAttended) {
                Label("Marcar como asistida", systemImage: "checkmark.circle.fill")
                    .font(.caption.bold())
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 7)
                    .background(Color.green.opacity(0.15))
                    .foregroundStyle(.green)
                    .cornerRadius(8)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 4)
    }
}

//Subvista de Medicamento Pendiente
struct PendingMedicationRow: View {
    let medication: Medication
    let handledCount: Int
    let scheduleHint: String
    let onTake: () -> Void
    let onSkip: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 6) {
                        Image(systemName: "pills.fill")
                            .foregroundStyle(.blue)
                        Text(medication.name)
                            .font(.headline)
                        Text(medication.category)
                            .font(.caption2.bold())
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.15))
                            .foregroundStyle(.blue)
                            .cornerRadius(6)
                    }
                    Text("Dosis: \(medication.dose) • \(medication.scheduleSummary)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    
                    Text(scheduleHint)
                        .font(.caption.bold())
                        .foregroundStyle(.blue)
                }
                
                Spacer()
                
                Text("\(handledCount)/\(medication.dailyMaxDoses) hoy")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.orange.opacity(0.15))
                    .foregroundStyle(.orange)
                    .cornerRadius(8)
            }
            
            HStack(spacing: 12) {
                Button(action: onTake) {
                    Label("Tomar dosis", systemImage: "checkmark.circle.fill")
                        .font(.subheadline.bold())
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color.green)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
                
                Button(action: onSkip) {
                    Label("Omitir", systemImage: "xmark.circle")
                        .font(.subheadline)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(Color(.systemGray5))
                        .foregroundColor(.primary)
                        .cornerRadius(8)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 6)
    }
}

//Subvista de Toma Gestionada con Boton Deshacer
struct HandledLogRow: View {
    let log: DoseLog
    let onUndo: () -> Void
    
    var body: some View {
        HStack {
            Image(systemName: "pills.fill")
                .foregroundStyle(log.status == .taken ? .green : .orange)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(log.medicationName)
                    .font(.subheadline.bold())
                Text("\(log.status.rawValue) a las \(log.takenAt.formatted(date: .omitted, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button(action: onUndo) {
                Label("Deshacer", systemImage: "arrow.uturn.backward")
                    .font(.caption.bold())
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .background(Color.red.opacity(0.12))
                    .foregroundStyle(.red)
                    .cornerRadius(6)
            }
            .buttonStyle(.plain)
        }
        .padding(.vertical, 2)
    }
}
