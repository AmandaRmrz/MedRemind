//
//  MedicamentosViewModel.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import Foundation
import FirebaseFirestore

@MainActor
class MedicationViewModel: ObservableObject {
    @Published var medications: [Medication] = []
    @Published var doseLogs: [DoseLog] = []
    @Published var customCategories: [CustomCategory] = []
    @Published var appointments: [MedicalAppointment] = []
    @Published var isLoading = false
    @Published var alertMessage = ""
    @Published var showAlert = false
    
    private let db = Firestore.firestore()
    private var medsListener: ListenerRegistration?
    private var logsListener: ListenerRegistration?
    private var categoriesListener: ListenerRegistration?
    private var appointmentsListener: ListenerRegistration?
    
    var allAvailableCategories: [String] {
        let defaults = DefaultCategory.allCases.map { $0.rawValue }
        let customs = customCategories.map { $0.name }
        var combined = defaults
        for cat in customs where !combined.contains(where: { $0.caseInsensitiveCompare(cat) == .orderedSame }) {
            combined.append(cat)
        }
        return combined
    }
    
    var todayMedications: [Medication] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        
        return medications.filter { med in
            let start = calendar.startOfDay(for: med.startDate)
            let end = calendar.startOfDay(for: med.endDate)
            return med.status == .active && today >= start && today <= end
        }
    }
    
    var upcomingAppointments: [MedicalAppointment] {
        let startOfToday = Calendar.current.startOfDay(for: Date())
        return appointments
            .filter { $0.status == .scheduled && $0.date >= startOfToday }
            .sorted { $0.date < $1.date }
    }
    
    var todayHandledLogs: [DoseLog] {
        let calendar = Calendar.current
        return doseLogs
            .filter { calendar.isDateInToday($0.takenAt) }
            .sorted { $0.takenAt > $1.takenAt }
    }
    
    var pendingTodayMedications: [Medication] {
        let now = Date()
        return todayMedications.filter { med in
            let handled = handledCountToday(for: med)
            if med.scheduleType == .timeOfDay {
                let validSlots = med.activeTimeOfDaySlotsRemaining(at: now)
                let totalAllowedNow = min(med.dailyMaxDoses, validSlots + handled)
                return handled < totalAllowedNow
            }
            return handled < med.dailyMaxDoses
        }
    }
    
    func handledCountToday(for medication: Medication) -> Int {
        guard let medId = medication.id else { return 0 }
        return todayHandledLogs.filter { $0.medicationId == medId }.count
    }
    
    func takenCountToday(for medication: Medication) -> Int {
        guard let medId = medication.id else { return 0 }
        return todayHandledLogs.filter { $0.medicationId == medId && $0.status == .taken }.count
    }
    
    func lastHandledDateToday(for medication: Medication) -> Date? {
        guard let medId = medication.id else { return nil }
        return todayHandledLogs
            .filter { $0.medicationId == medId }
            .max(by: { $0.takenAt < $1.takenAt })?.takenAt
    }
    
    func scheduleHintText(for medication: Medication) -> String {
        let handledCount = handledCountToday(for: medication)
        
        if medication.scheduleType == .timeOfDay {
            let calendar = Calendar.current
            let now = Date()
            let currentMins = calendar.component(.hour, from: now) * 60 + calendar.component(.minute, from: now)
            let morningLimit = medication.morningEndHour * 60 + medication.morningEndMinute
            let mCount = medication.takeInMorning ? max(1, medication.morningDosesCount) : 0
            let nCount = medication.takeInNight ? max(1, medication.nightDosesCount) : 0
            
            if medication.takeInMorning && medication.takeInNight {
                if currentMins > morningLimit || handledCount >= mCount {
                    return "Pendiente en Noche (\(nCount) \(nCount == 1 ? "toma" : "tomas")): \(medication.nightTimeRange)"
                } else {
                    let faltanManana = mCount - handledCount
                    return "Pendiente en Mañana (\(faltanManana) de \(mCount)): \(medication.morningTimeRange)"
                }
            } else if medication.takeInMorning {
                let faltan = max(1, mCount - handledCount)
                return "Faltan \(faltan) \(faltan == 1 ? "toma" : "tomas") antes de las \(medication.morningTimeRange.components(separatedBy: " - ").last ?? "10:00 AM")"
            } else if medication.takeInNight {
                let faltan = max(1, nCount - handledCount)
                return "Faltan \(faltan) \(faltan == 1 ? "toma" : "tomas") en la Noche: \(medication.nightTimeRange)"
            }
        }
        
        if let lastDate = lastHandledDateToday(for: medication),
           let nextTime = Calendar.current.date(byAdding: .hour, value: medication.intervalHours, to: lastDate) {
            return "Próxima toma: \(nextTime.formatted(date: .omitted, time: .shortened))"
        } else {
            return "Primera toma del día pendiente (Tómala ahora)"
        }
    }
    
    func startListening(userId: String) {
        stopListening()
        isLoading = true
        
        medsListener = db.collection("medications")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    self?.isLoading = false
                    if let error = error {
                        print("Error escuchando medicamentos: \(error.localizedDescription)")
                        return
                    }
                    guard let documents = snapshot?.documents else { return }
                    self?.medications = documents.compactMap { try? $0.data(as: Medication.self) }
                }
            }
        
        logsListener = db.collection("doseLogs")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    if let error = error {
                        print("Error escuchando historial: \(error.localizedDescription)")
                        return
                    }
                    guard let documents = snapshot?.documents else { return }
                    let logs = documents.compactMap { try? $0.data(as: DoseLog.self) }
                    self?.doseLogs = logs.sorted { $0.takenAt > $1.takenAt }
                }
            }
        
        categoriesListener = db.collection("categories")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    if let error = error {
                        print("Error escuchando categorías: \(error.localizedDescription)")
                        return
                    }
                    guard let documents = snapshot?.documents else { return }
                    let cats = documents.compactMap { try? $0.data(as: CustomCategory.self) }
                    self?.customCategories = cats.sorted { $0.name < $1.name }
                }
            }
        
        appointmentsListener = db.collection("appointments")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    if let error = error {
                        print("Error escuchando citas médicas: \(error.localizedDescription)")
                        return
                    }
                    guard let documents = snapshot?.documents else { return }
                    let items = documents.compactMap { try? $0.data(as: MedicalAppointment.self) }
                    // Ordenadas de la más próxima a la más lejana
                    self?.appointments = items.sorted { $0.date < $1.date }
                }
            }
    }
    
    func stopListening() {
        medsListener?.remove()
        logsListener?.remove()
        categoriesListener?.remove()
        appointmentsListener?.remove()
    }
    
    //Gestion de Categorias Personalizadas
    
    func addCustomCategory(name: String, userId: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        if allAvailableCategories.contains(where: { $0.caseInsensitiveCompare(trimmed) == .orderedSame }) {
            alertMessage = "La categoría '\(trimmed)' ya existe."
            showAlert = true
            return
        }
        
        let newCat = CustomCategory(name: trimmed, userId: userId)
        do {
            _ = try db.collection("categories").addDocument(from: newCat)
        } catch {
            alertMessage = "Error al crear categoría: \(error.localizedDescription)"
            showAlert = true
        }
    }
    
    func deleteCustomCategory(_ category: CustomCategory) {
        guard let id = category.id else { return }
        db.collection("categories").document(id).delete { [weak self] error in
            if let error = error {
                self?.alertMessage = "Error al eliminar categoría: \(error.localizedDescription)"
                self?.showAlert = true
            }
        }
    }
    
    //Gestion de Medicamentos
    
    func saveMedication(_ medication: Medication) {
        do {
            if let id = medication.id {
                try db.collection("medications").document(id).setData(from: medication)
            } else {
                _ = try db.collection("medications").addDocument(from: medication)
            }
        } catch {
            alertMessage = "Error al guardar: \(error.localizedDescription)"
            showAlert = true
        }
    }
    
    func deleteMedication(_ medication: Medication) {
        guard let id = medication.id else { return }
        db.collection("medications").document(id).delete { [weak self] error in
            if let error = error {
                self?.alertMessage = "Error al eliminar: \(error.localizedDescription)"
                self?.showAlert = true
            }
        }
    }
    
    //Registro y Anulacion de Dosis
    
    func logDose(medication: Medication, status: DoseStatus) {
        guard let medId = medication.id else { return }
        
        let handledToday = handledCountToday(for: medication)
        if handledToday >= medication.dailyMaxDoses {
            alertMessage = "Ya completaste o gestionaste las \(medication.dailyMaxDoses) dosis diarias permitidas de \(medication.name)."
            showAlert = true
            return
        }
        
        let newLog = DoseLog(
            medicationId: medId,
            medicationName: medication.name,
            category: medication.category,
            userId: medication.userId,
            takenAt: Date(),
            status: status
        )
        
        do {
            _ = try db.collection("doseLogs").addDocument(from: newLog)
            let nuevasGestionadas = handledToday + 1
            if status == .taken {
                alertMessage = "Dosis tomada (\(nuevasGestionadas)/\(medication.dailyMaxDoses) hoy) para \(medication.name)."
            } else {
                alertMessage = "Dosis omitida (\(nuevasGestionadas)/\(medication.dailyMaxDoses) hoy) para \(medication.name)."
            }
            showAlert = true
        } catch {
            alertMessage = "Error al registrar: \(error.localizedDescription)"
            showAlert = true
        }
    }
    
    func deleteDoseLog(_ log: DoseLog) {
        guard let logId = log.id else { return }
        db.collection("doseLogs").document(logId).delete { [weak self] error in
            DispatchQueue.main.async {
                if let error = error {
                    self?.alertMessage = "Error al deshacer registro: \(error.localizedDescription)"
                    self?.showAlert = true
                } else {
                    self?.alertMessage = "Se anuló el registro de \(log.medicationName). La dosis vuelve a estar pendiente."
                    self?.showAlert = true
                }
            }
        }
    }
    
    //Gestion de Citas Medicas
    
    func saveAppointment(_ appointment: MedicalAppointment) {
        do {
            if let id = appointment.id {
                try db.collection("appointments").document(id).setData(from: appointment)
            } else {
                _ = try db.collection("appointments").addDocument(from: appointment)
            }
        } catch {
            alertMessage = "Error al guardar cita: \(error.localizedDescription)"
            showAlert = true
        }
    }
    
    func updateAppointmentStatus(_ appointment: MedicalAppointment, status: AppointmentStatus) {
        var updated = appointment
        updated.status = status
        saveAppointment(updated)
        alertMessage = "Cita '\(appointment.title)' marcada como \(status.rawValue)."
        showAlert = true
    }
    
    func deleteAppointment(_ appointment: MedicalAppointment) {
        guard let id = appointment.id else { return }
        db.collection("appointments").document(id).delete { [weak self] error in
            if let error = error {
                self?.alertMessage = "Error al eliminar cita: \(error.localizedDescription)"
                self?.showAlert = true
            }
        }
    }
}
