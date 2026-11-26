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
    
    @State private var selectedSection = 0 // 0 = Tomas, 1 = Citas Médicas
    @State private var selectedStatusFilter = "Todos"
    @State private var selectedAppointmentStatus = "Todas"
    @State private var selectedCategoryFilter = "Todas"
    @State private var filterByDate = false
    @State private var selectedDate = Date()
    
    let statusFilters = ["Todos", "Tomada", "Omitida"]
    var appointmentStatusFilters: [String] {
        ["Todas"] + AppointmentStatus.allCases.map { $0.rawValue }
    }
    var categoryFilters: [String] {
        ["Todas"] + medVM.allAvailableCategories
    }
    
    var filteredLogs: [DoseLog] {
        medVM.doseLogs.filter { log in
            let matchesStatus = (selectedStatusFilter == "Todos") || (log.status.rawValue == selectedStatusFilter)
            let matchesCategory = (selectedCategoryFilter == "Todas") || (log.category == selectedCategoryFilter)
            let matchesDate = !filterByDate || Calendar.current.isDate(log.takenAt, inSameDayAs: selectedDate)
            return matchesStatus && matchesCategory && matchesDate
        }
    }
    
    var filteredAppointments: [MedicalAppointment] {
        medVM.appointments.filter { appt in
            let matchesStatus = (selectedAppointmentStatus == "Todas") || (appt.status.rawValue == selectedAppointmentStatus)
            let matchesDate = !filterByDate || Calendar.current.isDate(appt.date, inSameDayAs: selectedDate)
            return matchesStatus && matchesDate
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                Picker("Tipo de historial", selection: $selectedSection) {
                    Text("Tomas").tag(0)
                    Text("Citas Médicas").tag(1)
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                if selectedSection == 0 {
                    // Filtros para Tomas
                    Picker("Filtrar por estado", selection: $selectedStatusFilter) {
                        ForEach(statusFilters, id: \.self) { filter in
                            Text(filter).tag(filter)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                    
                    HStack {
                        Menu {
                            ForEach(categoryFilters, id: \.self) { cat in
                                Button(cat) { selectedCategoryFilter = cat }
                            }
                        } label: {
                            Label(selectedCategoryFilter == "Todas" ? "Categoría" : selectedCategoryFilter, systemImage: "line.3.horizontal.decrease.circle")
                                .font(.subheadline)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                        }
                        
                        Spacer()
                        
                        Toggle("Por fecha", isOn: $filterByDate)
                            .labelsHidden()
                        Text("Fecha:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        if filterByDate {
                            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                                .labelsHidden()
                        }
                    }
                    .padding(.horizontal)
                    
                    if filteredLogs.isEmpty {
                        ContentUnavailableView(
                            "Sin registros",
                            systemImage: "clock.arrow.circlepath",
                            description: Text("No hay tomas registradas con los filtros seleccionados.")
                        )
                    } else {
                        List(filteredLogs) { log in
                            HStack {
                                Image(systemName: log.status == .taken ? "checkmark.circle.fill" : "xmark.circle.fill")
                                    .foregroundStyle(log.status == .taken ? .green : .orange)
                                    .font(.title3)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(log.medicationName)
                                            .font(.headline)
                                        Text(log.category)
                                            .font(.caption2.bold())
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.blue.opacity(0.15))
                                            .foregroundStyle(.blue)
                                            .cornerRadius(6)
                                    }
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
                } else {
                    // Filtros para Citas Médicas
                    HStack {
                        Menu {
                            ForEach(appointmentStatusFilters, id: \.self) { st in
                                Button(st) { selectedAppointmentStatus = st }
                            }
                        } label: {
                            Label(selectedAppointmentStatus == "Todas" ? "Estado" : selectedAppointmentStatus, systemImage: "line.3.horizontal.decrease.circle")
                                .font(.subheadline)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                        }
                        
                        Spacer()
                        
                        Toggle("Por fecha", isOn: $filterByDate)
                            .labelsHidden()
                        Text("Fecha:")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        
                        if filterByDate {
                            DatePicker("", selection: $selectedDate, displayedComponents: .date)
                                .labelsHidden()
                        }
                    }
                    .padding(.horizontal)
                    
                    if filteredAppointments.isEmpty {
                        ContentUnavailableView(
                            "Sin citas",
                            systemImage: "stethoscope",
                            description: Text("No hay citas médicas con los filtros seleccionados.")
                        )
                    } else {
                        List(filteredAppointments) { appt in
                            HStack {
                                Image(systemName: "stethoscope.circle.fill")
                                    .foregroundStyle(appt.status == .attended ? .green : (appt.status == .cancelled ? .red : .blue))
                                    .font(.title3)
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(appt.title)
                                        .font(.headline)
                                    Text(appt.date.formatted(date: .abbreviated, time: .shortened))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    if !appt.location.isEmpty {
                                        Text(appt.location)
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                
                                Spacer()
                                
                                Text(appt.status.rawValue)
                                    .font(.caption.bold())
                                    .foregroundStyle(appt.status == .attended ? .green : (appt.status == .cancelled ? .red : .blue))
                            }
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
