//
//  TratamientosView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import SwiftUI

struct MedicationListView: View {
    let userId: String
    @ObservedObject var medVM: MedicationViewModel
    @State private var showingAddForm = false
    @State private var selectedMed: Medication?
    
    var body: some View {
        NavigationStack {
            List {
                ForEach(medVM.medications) { med in
                    Button {
                        selectedMed = med
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(med.name)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text("\(med.dose) • \(med.frequency)")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Text(med.status.rawValue)
                                .font(.caption.bold())
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(statusColor(med.status).opacity(0.15))
                                .foregroundStyle(statusColor(med.status))
                                .cornerRadius(8)
                        }
                    }
                }
                .onDelete { indexSet in
                    indexSet.map { medVM.medications[$0] }.forEach(medVM.deleteMedication)
                }
            }
            .navigationTitle("Tratamientos")
            .toolbar {
                Button {
                    showingAddForm = true
                } label: {
                    Image(systemName: "plus")
                }
            }
            .sheet(isPresented: $showingAddForm) {
                MedicationFormView(userId: userId, medVM: medVM, existingMed: nil)
            }
            .sheet(item: $selectedMed) { med in
                MedicationFormView(userId: userId, medVM: medVM, existingMed: med)
            }
        }
    }
    
    private func statusColor(_ status: MedicationStatus) -> Color {
        switch status {
        case .active: return .green
        case .paused: return .orange
        case .finished: return .gray
        }
    }
}

struct MedicationFormView: View {
    @Environment(\.dismiss) var dismiss
    let userId: String
    @ObservedObject var medVM: MedicationViewModel
    let existingMed: Medication?
    
    @State private var name = ""
    @State private var dose = ""
    @State private var frequency = ""
    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var status: MedicationStatus = .active
    @State private var isReminderActive = true
    @State private var showValidationError = false
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Datos del Medicamento") {
                    TextField("Nombre (ej. Amoxicilina)", text: $name)
                    TextField("Dosis (ej. 500 mg)", text: $dose)
                    TextField("Frecuencia (ej. Cada 8 horas)", text: $frequency)
                }
                
                Section("Duración del Tratamiento") {
                    DatePicker("Fecha de inicio", selection: $startDate, displayedComponents: .date)
                    DatePicker("Fecha de fin", selection: $endDate, in: startDate..., displayedComponents: .date)
                }
                
                Section("Estado") {
                    Toggle("Tratamiento Activo", isOn: $isReminderActive)
                        .onChange(of: isReminderActive) { _, newValue in
                            status = newValue ? .active : .paused
                        }
                    
                    Picker("Estado detallado", selection: $status) {
                        ForEach(MedicationStatus.allCases, id: \.self) { st in
                            Text(st.rawValue).tag(st)
                        }
                    }
                }
            }
            .navigationTitle(existingMed == nil ? "Nuevo Medicamento" : "Editar Medicamento")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancelar") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") {
                        guard !name.trimmingCharacters(in: .whitespaces).isEmpty,
                              !dose.trimmingCharacters(in: .whitespaces).isEmpty else {
                            showValidationError = true
                            return
                        }
                        let med = Medication(
                            id: existingMed?.id,
                            name: name,
                            dose: dose,
                            frequency: frequency.isEmpty ? "Diario" : frequency,
                            startDate: startDate,
                            endDate: endDate,
                            userId: userId,
                            status: status
                        )
                        medVM.saveMedication(med)
                        dismiss()
                    }
                }
            }
            .onAppear {
                if let med = existingMed {
                    name = med.name
                    dose = med.dose
                    frequency = med.frequency
                    startDate = med.startDate
                    endDate = med.endDate
                    status = med.status
                    isReminderActive = (med.status == .active)
                }
            }
            .alert("Campos incompletos", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text("El nombre y la dosis del medicamento son obligatorios.")
            }
        }
    }
}
