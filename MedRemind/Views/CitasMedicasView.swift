//
//  CitasMedicasView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 25/11/26.
//

import SwiftUI

struct AppointmentsView: View {
    let userId: String
    @ObservedObject var medVM: MedicationViewModel
    @State private var showingAddForm = false
    @State private var selectedAppointment: MedicalAppointment?
    @State private var selectedStatusFilter: String = "Pendiente"
    @State private var apptToDelete: MedicalAppointment?
    @State private var showDeleteAlert = false
    
    var statusOptions: [String] {
        ["Todas"] + AppointmentStatus.allCases.map { $0.rawValue }
    }
    
    var filteredAppointments: [MedicalAppointment] {
        medVM.appointments.filter { appt in
            selectedStatusFilter == "Todas" || appt.status.rawValue == selectedStatusFilter
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("Estado", selection: $selectedStatusFilter) {
                    ForEach(statusOptions, id: \.self) { st in
                        Text(st).tag(st)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                .padding(.top, 4)
                
                if filteredAppointments.isEmpty {
                    ContentUnavailableView(
                        "Sin citas médicas",
                        systemImage: "stethoscope",
                        description: Text("No tienes citas registradas en esta categoría. Toca '+' para agendar una.")
                    )
                } else {
                    List {
                        ForEach(filteredAppointments) { appt in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Button {
                                        selectedAppointment = appt
                                    } label: {
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(appt.title)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            
                                            Text(appt.date.formatted(date: .long, time: .shortened))
                                                .font(.subheadline.bold())
                                                .foregroundStyle(.purple)
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    
                                    Spacer()
                                    
                                    Text(appt.status.rawValue)
                                        .font(.caption.bold())
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(statusColor(appt.status).opacity(0.15))
                                        .foregroundStyle(statusColor(appt.status))
                                        .cornerRadius(8)
                                }
                                
                                if !appt.doctorName.isEmpty {
                                    Label("Dr(a). \(appt.doctorName)", systemImage: "person.text.rectangle")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                
                                if !appt.location.isEmpty {
                                    Label(appt.location, systemImage: "mappin.and.ellipse")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                
                                if !appt.notes.isEmpty {
                                    Text("Notas: \(appt.notes)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .italic()
                                }
                                
                                if appt.status == .scheduled {
                                    HStack(spacing: 10) {
                                        Button {
                                            medVM.updateAppointmentStatus(appt, status: .attended)
                                        } label: {
                                            Label("Marcar asistida", systemImage: "checkmark.circle")
                                                .font(.caption.bold())
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 6)
                                                .background(Color.green.opacity(0.15))
                                                .foregroundStyle(.green)
                                                .cornerRadius(8)
                                        }
                                        .buttonStyle(.plain)
                                        
                                        Button {
                                            medVM.updateAppointmentStatus(appt, status: .cancelled)
                                        } label: {
                                            Label("Cancelar cita", systemImage: "xmark.circle")
                                                .font(.caption.bold())
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 6)
                                                .background(Color.red.opacity(0.12))
                                                .foregroundStyle(.red)
                                                .cornerRadius(8)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                    .padding(.top, 2)
                                }
                            }
                            .padding(.vertical, 4)
                            .swipeActions(edge: .trailing) {
                                Button(role: .destructive) {
                                    apptToDelete = appt
                                    showDeleteAlert = true
                                } label: {
                                    Label("Eliminar", systemImage: "trash")
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Citas Médicas")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showingAddForm = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showingAddForm) {
                AppointmentFormView(userId: userId, medVM: medVM, existingAppointment: nil)
            }
            .sheet(item: $selectedAppointment) { appt in
                AppointmentFormView(userId: userId, medVM: medVM, existingAppointment: appt)
            }
            .alert("Eliminar cita", isPresented: $showDeleteAlert) {
                Button("Cancelar", role: .cancel) { }
                Button("Eliminar", role: .destructive) {
                    if let appt = apptToDelete {
                        medVM.deleteAppointment(appt)
                    }
                }
            } message: {
                Text("¿Seguro que deseas eliminar la cita '\(apptToDelete?.title ?? "")'?")
            }
            .alert("Aviso", isPresented: $medVM.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(medVM.alertMessage)
            }
        }
    }
    
    private func statusColor(_ status: AppointmentStatus) -> Color {
        switch status {
        case .scheduled: return .orange
        case .attended: return .green
        case .cancelled: return .red
        }
    }
}

//Formulario de Cita Medica
struct AppointmentFormView: View {
    @Environment(\.dismiss) var dismiss
    let userId: String
    @ObservedObject var medVM: MedicationViewModel
    let existingAppointment: MedicalAppointment?
    
    @State private var title = ""
    @State private var doctorName = ""
    @State private var location = ""
    @State private var notes = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 1, to: Date()) ?? Date()
    @State private var status: AppointmentStatus = .scheduled
    @State private var showValidationAlert = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Detalles de la Consulta") {
                    TextField("Especialidad o motivo (ej. Cardiología, Control)", text: $title)
                    TextField("Nombre del médico (opcional)", text: $doctorName)
                    TextField("Clínica u hospital (opcional)", text: $location)
                }
                
                Section("Fecha y Hora") {
                    DatePicker("Fecha y hora", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }
                
                Section("Indicaciones o Notas") {
                    TextField("Ej. Acudir en ayunas, llevar exámenes...", text: $notes, axis: .vertical)
                        .lineLimit(3...5)
                }
                
                if existingAppointment != nil {
                    Section("Estado de la Cita") {
                        Picker("Estado", selection: $status) {
                            ForEach(AppointmentStatus.allCases, id: \.self) { st in
                                Text(st.rawValue).tag(st)
                            }
                        }
                    }
                }
            }
            .navigationTitle(existingAppointment == nil ? "Nueva Cita" : "Editar Cita")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else {
                            showValidationAlert = true
                            return
                        }
                        
                        let appointment = MedicalAppointment(
                            id: existingAppointment?.id,
                            title: title.trimmingCharacters(in: .whitespaces),
                            doctorName: doctorName.trimmingCharacters(in: .whitespaces),
                            location: location.trimmingCharacters(in: .whitespaces),
                            notes: notes.trimmingCharacters(in: .whitespaces),
                            date: date,
                            userId: userId,
                            status: status
                        )
                        medVM.saveAppointment(appointment)
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let appt = existingAppointment {
                    title = appt.title
                    doctorName = appt.doctorName
                    location = appt.location
                    notes = appt.notes
                    date = appt.date
                    status = appt.status
                }
            }
            .alert("Campo obligatorio", isPresented: $showValidationAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Ingresa el motivo o especialidad de la cita médica.")
            }
        }
    }
}
