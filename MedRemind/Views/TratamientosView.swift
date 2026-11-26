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
    @State private var showingCategoryManager = false
    @State private var selectedMed: Medication?
    @State private var selectedCategoryFilter: String = "Todas"
    @State private var selectedStatusFilter: String = "Todos"
    @State private var medToDelete: Medication?
    @State private var showDeleteConfirmation = false
    
    var categoryOptions: [String] {
        ["Todas"] + medVM.allAvailableCategories
    }
    
    var statusOptions: [String] {
        ["Todos"] + MedicationStatus.allCases.map { $0.rawValue }
    }
    
    var filteredMedications: [Medication] {
        medVM.medications.filter { med in
            let matchesCategory = (selectedCategoryFilter == "Todas") || (med.category == selectedCategoryFilter)
            let matchesStatus = (selectedStatusFilter == "Todos") || (med.status.rawValue == selectedStatusFilter)
            return matchesCategory && matchesStatus
        }
    }
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 10) {
                HStack {
                    Menu {
                        ForEach(categoryOptions, id: \.self) { category in
                            Button {
                                selectedCategoryFilter = category
                            } label: {
                                HStack {
                                    Text(category)
                                    if selectedCategoryFilter == category {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Label(
                            selectedCategoryFilter == "Todas" ? "Categoría" : selectedCategoryFilter,
                            systemImage: "line.3.horizontal.decrease.circle"
                        )
                        .font(.subheadline)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    
                    Spacer()
                    
                    Menu {
                        ForEach(statusOptions, id: \.self) { status in
                            Button {
                                selectedStatusFilter = status
                            } label: {
                                HStack {
                                    Text(status)
                                    if selectedStatusFilter == status {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        }
                    } label: {
                        Label(
                            selectedStatusFilter == "Todos" ? "Estado" : selectedStatusFilter,
                            systemImage: "slider.horizontal.3"
                        )
                        .font(.subheadline)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 4)
                
                if filteredMedications.isEmpty {
                    ContentUnavailableView(
                        "Sin tratamientos",
                        systemImage: "pills",
                        description: Text("No hay medicamentos registrados con los filtros seleccionados.")
                    )
                } else {
                    List {
                        ForEach(filteredMedications) { med in
                            HStack {
                                Button {
                                    selectedMed = med
                                } label: {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(med.name)
                                                .font(.headline)
                                                .foregroundStyle(.primary)
                                            Text(med.category)
                                                .font(.caption2.bold())
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(Color.blue.opacity(0.15))
                                                .foregroundStyle(.blue)
                                                .cornerRadius(6)
                                        }
                                        Text("\(med.dose) • \(med.scheduleSummary)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                .buttonStyle(.plain)
                                
                                Spacer()
                                
                                Text(med.status.rawValue)
                                    .font(.caption.bold())
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(statusColor(med.status).opacity(0.15))
                                    .foregroundStyle(statusColor(med.status))
                                    .cornerRadius(8)
                                
                                Button(role: .destructive) {
                                    medToDelete = med
                                    showDeleteConfirmation = true
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.red)
                                        .padding(.leading, 8)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .onDelete { indexSet in
                            indexSet.map { filteredMedications[$0] }.forEach(medVM.deleteMedication)
                        }
                    }
                }
            }
            .navigationTitle("Tratamientos")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 14) {
                        Button {
                            showingCategoryManager = true
                        } label: {
                            Image(systemName: "tag")
                        }
                        
                        Button {
                            showingAddForm = true
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showingCategoryManager) {
                CategoryManagerView(userId: userId, medVM: medVM)
            }
            .sheet(isPresented: $showingAddForm) {
                MedicationFormView(userId: userId, medVM: medVM, existingMed: nil)
            }
            .sheet(item: $selectedMed) { med in
                MedicationFormView(userId: userId, medVM: medVM, existingMed: med)
            }
            .alert("Eliminar medicamento", isPresented: $showDeleteConfirmation) {
                Button("Cancelar", role: .cancel) { }
                Button("Eliminar", role: .destructive) {
                    if let med = medToDelete {
                        medVM.deleteMedication(med)
                    }
                }
            } message: {
                Text("¿Seguro que deseas eliminar \(medToDelete?.name ?? "este medicamento")?")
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

struct CategoryManagerView: View {
    @Environment(\.dismiss) var dismiss
    let userId: String
    @ObservedObject var medVM: MedicationViewModel
    @State private var newCategoryName = ""
    
    var body: some View {
        NavigationStack {
            List {
                Section("Crear nueva categoría") {
                    HStack {
                        TextField("Ej. Alergias, Corazón, Diabetes...", text: $newCategoryName)
                        Button {
                            medVM.addCustomCategory(name: newCategoryName, userId: userId)
                            newCategoryName = ""
                        } label: {
                            Text("Agregar")
                                .bold()
                        }
                        .disabled(newCategoryName.trimmingCharacters(in: .whitespaces).isEmpty)
                    }
                }
                
                Section("Mis categorías personalizadas") {
                    if medVM.customCategories.isEmpty {
                        Text("Aún no has creado categorías personalizadas.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(medVM.customCategories) { cat in
                            HStack {
                                Image(systemName: "tag.fill")
                                    .foregroundStyle(.blue)
                                Text(cat.name)
                                Spacer()
                                Button(role: .destructive) {
                                    medVM.deleteCustomCategory(cat)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.red)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                        .onDelete { indexSet in
                            indexSet.map { medVM.customCategories[$0] }.forEach(medVM.deleteCustomCategory)
                        }
                    }
                }
                
                Section("Categorías predeterminadas del sistema") {
                    ForEach(DefaultCategory.allCases, id: \.self) { defCat in
                        HStack {
                            Text(defCat.rawValue)
                                .foregroundStyle(.secondary)
                            Spacer()
                            Text("Fija")
                                .font(.caption2)
                                .foregroundStyle(.tertiary)
                        }
                    }
                }
            }
            .navigationTitle("Categorías")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Listo") { dismiss() }
                }
            }
            .alert("Aviso", isPresented: $medVM.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(medVM.alertMessage)
            }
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
    @State private var scheduleType: ScheduleType = .interval
    @State private var intervalHours = 8
    
    @State private var morningDosesCount = 1
    @State private var morningStart = Calendar.current.date(bySettingHour: 7, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var morningEnd = Calendar.current.date(bySettingHour: 10, minute: 0, second: 0, of: Date()) ?? Date()
    
    @State private var nightDosesCount = 0
    @State private var nightStart = Calendar.current.date(bySettingHour: 19, minute: 0, second: 0, of: Date()) ?? Date()
    @State private var nightEnd = Calendar.current.date(bySettingHour: 22, minute: 0, second: 0, of: Date()) ?? Date()
    
    @State private var category: String = "General"
    @State private var startDate = Date()
    @State private var endDate = Calendar.current.date(byAdding: .day, value: 7, to: Date()) ?? Date()
    @State private var status: MedicationStatus = .active
    @State private var isReminderActive = true
    @State private var validationMessage = ""
    @State private var showValidationError = false
    
    let quickIntervals = [3, 4, 6, 8, 12, 24]
    
    var calculatedDailyDoses: Int {
        if scheduleType == .timeOfDay {
            return morningDosesCount + nightDosesCount
        }
        return max(1, 24 / max(1, intervalHours))
    }
    
    var formattedMorningRange: String {
        "\(morningStart.formatted(date: .omitted, time: .shortened)) - \(morningEnd.formatted(date: .omitted, time: .shortened))"
    }
    
    var formattedNightRange: String {
        "\(nightStart.formatted(date: .omitted, time: .shortened)) - \(nightEnd.formatted(date: .omitted, time: .shortened))"
    }
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Datos del Medicamento") {
                    TextField("Nombre (ej. Losartán, Melatonina)", text: $name)
                    TextField("Dosis (ej. 1 tableta, 50 mg)", text: $dose)
                    
                    Picker("Categoría", selection: $category) {
                        ForEach(medVM.allAvailableCategories, id: \.self) { cat in
                            Text(cat).tag(cat)
                        }
                    }
                }
                
                Section("Frecuencia y Horario") {
                    Picker("Tipo de frecuencia", selection: $scheduleType) {
                        ForEach(ScheduleType.allCases, id: \.self) { type in
                            Text(type.rawValue).tag(type)
                        }
                    }
                    .pickerStyle(.segmented)
                    
                    if scheduleType == .interval {
                        Stepper(value: $intervalHours, in: 1...24) {
                            HStack {
                                Text("Intervalo:")
                                Spacer()
                                Text("Cada \(intervalHours) \(intervalHours == 1 ? "hora" : "horas")")
                                    .bold()
                                    .foregroundStyle(.blue)
                            }
                        }
                        
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(quickIntervals, id: \.self) { hrs in
                                    Button {
                                        intervalHours = hrs
                                    } label: {
                                        Text("\(hrs)h")
                                            .font(.caption.bold())
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(intervalHours == hrs ? Color.blue : Color(.systemGray5))
                                            .foregroundColor(intervalHours == hrs ? .white : .primary)
                                            .cornerRadius(8)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.vertical, 2)
                        }
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label("En la Mañana", systemImage: "sunrise.fill")
                                    .foregroundStyle(.orange)
                                    .bold()
                                Spacer()
                                Picker("Tomas mañana", selection: $morningDosesCount) {
                                    Text("0").tag(0)
                                    Text("1").tag(1)
                                    Text("2").tag(2)
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 140)
                            }
                            
                            if morningDosesCount > 0 {
                                HStack {
                                    DatePicker("De", selection: $morningStart, displayedComponents: .hourAndMinute)
                                    DatePicker("a", selection: $morningEnd, displayedComponents: .hourAndMinute)
                                }
                                .font(.subheadline)
                            }
                        }
                        .padding(.vertical, 4)
                        
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Label("En la Noche", systemImage: "moon.stars.fill")
                                    .foregroundStyle(.indigo)
                                    .bold()
                                Spacer()
                                Picker("Tomas noche", selection: $nightDosesCount) {
                                    Text("0").tag(0)
                                    Text("1").tag(1)
                                    Text("2").tag(2)
                                }
                                .pickerStyle(.segmented)
                                .frame(width: 140)
                            }
                            
                            if nightDosesCount > 0 {
                                HStack {
                                    DatePicker("De", selection: $nightStart, displayedComponents: .hourAndMinute)
                                    DatePicker("a", selection: $nightEnd, displayedComponents: .hourAndMinute)
                                }
                                .font(.subheadline)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    
                    HStack {
                        Text("Dosis máximas al día:")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text("\(calculatedDailyDoses) \(calculatedDailyDoses == 1 ? "toma" : "tomas") / día")
                            .font(.subheadline.bold())
                            .foregroundStyle(.green)
                    }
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
                        saveAction()
                    }
                }
            }
            .onAppear {
                loadExistingData()
            }
            .alert("Datos incompletos", isPresented: $showValidationError) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(validationMessage)
            }
        }
    }
    
    private func saveAction() {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty,
              !dose.trimmingCharacters(in: .whitespaces).isEmpty else {
            validationMessage = "El nombre y la dosis del medicamento son obligatorios."
            showValidationError = true
            return
        }
        
        let takeInMorning = morningDosesCount > 0
        let takeInNight = nightDosesCount > 0
        
        if scheduleType == .timeOfDay && !takeInMorning && !takeInNight {
            validationMessage = "Elige al menos 1 toma en la Mañana o en la Noche."
            showValidationError = true
            return
        }
        
        let calendar = Calendar.current
        let mEndH = calendar.component(.hour, from: morningEnd)
        let mEndM = calendar.component(.minute, from: morningEnd)
        let nEndH = calendar.component(.hour, from: nightEnd)
        let nEndM = calendar.component(.minute, from: nightEnd)
        
        let freqText: String
        if scheduleType == .timeOfDay {
            let mStr = "\(morningDosesCount) en Mañana (\(formattedMorningRange))"
            let nStr = "\(nightDosesCount) en Noche (\(formattedNightRange))"
            if takeInMorning && takeInNight {
                freqText = "\(mStr) y \(nStr)"
            } else if takeInMorning {
                freqText = mStr
            } else {
                freqText = nStr
            }
        } else {
            freqText = "Cada \(intervalHours) \(intervalHours == 1 ? "hora" : "horas")"
        }
        
        let med = Medication(
            id: existingMed?.id,
            name: name,
            dose: dose,
            frequency: freqText,
            scheduleType: scheduleType,
            intervalHours: intervalHours,
            takeInMorning: takeInMorning,
            morningDosesCount: max(1, morningDosesCount),
            morningTimeRange: formattedMorningRange,
            morningEndHour: mEndH,
            morningEndMinute: mEndM,
            takeInNight: takeInNight,
            nightDosesCount: max(1, nightDosesCount),
            nightTimeRange: formattedNightRange,
            nightEndHour: nEndH,
            nightEndMinute: nEndM,
            category: category,
            startDate: startDate,
            endDate: endDate,
            userId: userId,
            status: status
        )
        medVM.saveMedication(med)
        dismiss()
    }
    
    private func loadExistingData() {
        guard let med = existingMed else { return }
        name = med.name
        dose = med.dose
        scheduleType = med.scheduleType
        intervalHours = med.intervalHours
        morningDosesCount = med.takeInMorning ? max(1, med.morningDosesCount) : 0
        if let restoredMorningEnd = Calendar.current.date(bySettingHour: med.morningEndHour, minute: med.morningEndMinute, second: 0, of: Date()) {
            morningEnd = restoredMorningEnd
        }
        nightDosesCount = med.takeInNight ? max(1, med.nightDosesCount) : 0
        if let restoredNightEnd = Calendar.current.date(bySettingHour: med.nightEndHour, minute: med.nightEndMinute, second: 0, of: Date()) {
            nightEnd = restoredNightEnd
        }
        category = med.category
        startDate = med.startDate
        endDate = med.endDate
        status = med.status
        isReminderActive = (med.status == .active)
    }
}
