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
    @State private var selectedStatusFilter = "Todas"
    @State private var appointmentToDelete: MedicalAppointment?
    @State private var showDeleteConfirmation = false
    
    var statusOptions: [String] {
        ["Todas"] + AppointmentStatus.allCases.map { $0.rawValue }
    }
    
    var filteredAppointments: [MedicalAppointment] {
        if selectedStatusFilter == "Todas" {
            return medVM.appointments
        }
        return medVM.appointments.filter { $0.status.rawValue == selectedStatusFilter }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("Estado de cita", selection: $selectedStatusFilter) {
                    ForEach(statusOptions, id: \.self) { status in
                        Text(status).tag(status)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                if filteredAppointments.isEmpty {
                    ContentUnavailableView(
                        "Sin citas médicas",
                        systemImage: "stethoscope",
                        description: Text("No tienes citas médicas registradas en este estado.")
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
                                            
                                            if !appt.doctorName.isEmpty {
                                                Label("Dr(a). \(appt.doctorName)", systemImage: "person.text.rectangle")
                                                    .font(.subheadline)
                                                    .foregroundStyle(.secondary)
                                            }
                                            
                                            Label(appt.date.formatted(date: .abbreviated, time: .shortened), systemImage: "calendar.badge.clock")
                                                .font(.caption.bold())
                                                .foregroundStyle(.blue)
                                            
                                            if !appt.location.isEmpty {
                                                Label(appt.location, systemImage: "mappin.and.ellipse")
                                                    .font(.caption)
                                                    .foregroundStyle(.secondary)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                    
                                    Spacer()
                                    
                                    VStack(alignment: .trailing, spacing: 8) {
                                        Text(appt.status.rawValue)
                                            .font(.caption.bold())
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 4)
                                            .background(statusColor(appt.status).opacity(0.15))
                                            .foregroundStyle(statusColor(appt.status))
                                            .cornerRadius(8)
                                        
                                        Button(role: .destructive) {
                                            appointmentToDelete = appt
                                            showDeleteConfirmation = true
                                        } label: {
                                            Image(systemName: "trash")
                                                .foregroundStyle(.red)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                                
                                if appt.status == .scheduled {
                                    HStack(spacing: 10) {
                                        Button {
                                            medVM.updateAppointmentStatus(appt, status: .attended)
                                        } label: {
                                            Label("Marcar Asistida", systemImage: "checkmark.circle.fill")
                                                .font(.caption.bold())
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 6)
                                                .background(Color.green)
                                                .foregroundColor(.white)
                                                .cornerRadius(8)
                                        }
                                        .buttonStyle(.plain)
                                        
                                        Button {
                                            medVM.updateAppointmentStatus(appt, status: .cancelled)
                                        } label: {
                                            Label("Cancelar Cita", systemImage: "xmark.circle")
                                                .font(.caption)
                                                .frame(maxWidth: .infinity)
                                                .padding(.vertical, 6)
                                                .background(Color.red.opacity(0.15))
                                                .foregroundColor(.red)
                                                .cornerRadius(8)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { indexSet in
                            indexSet.map { filteredAppointments[$0] }.forEach(medVM.deleteAppointment)
                        }
                    }
                }
            }
            .navigationTitle("Citas Médicas")
            .toolbar {
                Button {
                    showingAddForm = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            .sheet(isPresented: $showingAddForm) {
                AppointmentFormView(userId: userId, medVM: medVM, existingAppointment: nil)
            }
            .sheet(item: $selectedAppointment) { appt in
                AppointmentFormView(userId: userId, medVM: medVM, existingAppointment: appt)
            }
            .alert("Eliminar cita", isPresented: $showDeleteConfirmation) {
                Button("Cancelar", role: .cancel) { }
                Button("Eliminar", role: .destructive) {
                    if let appt = appointmentToDelete {
                        medVM.deleteAppointment(appt)
                    }
                }
            } message: {
                Text("¿Seguro que deseas eliminar la cita '\(appointmentToDelete?.title ?? "")'?")
            }
        }
    }
    
    private func statusColor(_ status: AppointmentStatus) -> Color {
        switch status {
        case .scheduled: return .blue
        case .attended: return .green
        case .cancelled: return .red
        }
    }
}

struct AppointmentFormView: View {
    @Environment(\.dismiss) var dismiss
    let userId: String
    @ObservedObject var medVM: MedicationViewModel
    let existingAppointment: MedicalAppointment?
    
    @State private var title = ""
    @State private var doctorName = ""
    @State private var location = ""
    @State private var notes = ""
    @State private var date = Date()
    @State private var status: AppointmentStatus = .scheduled
    @State private var showValidationError = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Detalles de la Cita") {
                    TextField("Motivo / Especialidad (ej. Cardiología)", text: $title)
                    TextField("Nombre del médico (opcional)", text: $doctorName)
                    TextField("Clínica / Hospital / Lugar", text: $location)
                    DatePicker("Fecha y hora", selection: $date, displayedComponents: [.date, .hourAndMinute])
                }
                
                Section("Notas y Estado") {
                    TextField("Indicaciones (ej. Ir en ayunas)", text: $notes)
                    Picker("Estado", selection: $status) {
                        ForEach(AppointmentStatus.allCases, id: \.self) { st in
                            Text(st.rawValue).tag(st)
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
                            showValidationError = true
                            return
                        }
                        let appt = MedicalAppointment(
                            id: existingAppointment?.id,
                            title: title,
                            doctorName: doctorName,
                            location: location,
                            notes: notes,
                            date: date,
                            userId: userId,
                            status: status
                        )
                        medVM.saveAppointment(appt)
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
            .alert("Campo obligatorio", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("Ingresa el motivo o especialidad de la cita médica.")
            }
        }
    }
}
