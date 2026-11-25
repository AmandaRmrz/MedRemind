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
    @Published var isLoading = false
    @Published var alertMessage = ""
    @Published var showAlert = false
    
    private let db = Firestore.firestore()
    private var medsListener: ListenerRegistration?
    private var logsListener: ListenerRegistration?
    private var categoriesListener: ListenerRegistration?
    
    // Lista combinada: categorías por defecto + categorías creadas por el usuario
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
    
    var todayTakenLogs: [DoseLog] {
        let calendar = Calendar.current
        return doseLogs
            .filter { calendar.isDateInToday($0.takenAt) && $0.status == .taken }
            .sorted { $0.takenAt > $1.takenAt }
    }
    
    var pendingTodayMedications: [Medication] {
        todayMedications.filter { med in
            takenCountToday(for: med) < med.dailyMaxDoses
        }
    }
    
    func takenCountToday(for medication: Medication) -> Int {
        guard let medId = medication.id else { return 0 }
        return todayTakenLogs.filter { $0.medicationId == medId }.count
    }
    
    func lastTakenDateToday(for medication: Medication) -> Date? {
        guard let medId = medication.id else { return nil }
        return todayTakenLogs
            .filter { $0.medicationId == medId }
            .max(by: { $0.takenAt < $1.takenAt })?.takenAt
    }
    
    func nextDoseTime(for medication: Medication) -> Date? {
        guard let lastDate = lastTakenDateToday(for: medication) else {
            return nil
        }
        return Calendar.current.date(byAdding: .hour, value: medication.intervalHours, to: lastDate)
    }
    
    func startListening(userId: String) {
        stopListening()
        isLoading = true
        
        medsListener = db.collection("medications")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    self?.isLoading = false
                    guard let documents = snapshot?.documents else { return }
                    self?.medications = documents.compactMap { try? $0.data(as: Medication.self) }
                }
            }
        
        logsListener = db.collection("doseLogs")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    guard let documents = snapshot?.documents else { return }
                    let logs = documents.compactMap { try? $0.data(as: DoseLog.self) }
                    self?.doseLogs = logs.sorted { $0.takenAt > $1.takenAt }
                }
            }
        
        categoriesListener = db.collection("categories")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                DispatchQueue.main.async {
                    guard let documents = snapshot?.documents else { return }
                    let cats = documents.compactMap { try? $0.data(as: CustomCategory.self) }
                    self?.customCategories = cats.sorted { $0.name < $1.name }
                }
            }
    }
    
    func stopListening() {
        medsListener?.remove()
        logsListener?.remove()
        categoriesListener?.remove()
    }
    
    // MARK: - Gestión de Categorías Personalizadas
    
    func addCustomCategory(name: String, userId: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        
        // Evitar duplicados (ignorando mayúsculas/minúsculas)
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
    
    // MARK: - Gestión de Medicamentos y Dosis
    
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
    
    func logDose(medication: Medication, status: DoseStatus) {
        guard let medId = medication.id else { return }
        
        let takenToday = takenCountToday(for: medication)
        if status == .taken && takenToday >= medication.dailyMaxDoses {
            alertMessage = "Ya completaste las \(medication.dailyMaxDoses) dosis diarias permitidas de \(medication.name). No puedes exceder la dosis."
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
            if status == .taken {
                let nuevasTomadas = takenToday + 1
                alertMessage = "Dosis registrada (\(nuevasTomadas)/\(medication.dailyMaxDoses) hoy) para \(medication.name)."
            } else {
                alertMessage = "Dosis de \(medication.name) marcada como omitida."
            }
            showAlert = true
        } catch {
            alertMessage = "Error al registrar toma: \(error.localizedDescription)"
            showAlert = true
        }
    }
}
