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
    @Published var isLoading = false
    @Published var alertMessage = ""
    @Published var showAlert = false
    
    private let db = Firestore.firestore()
    private var medsListener: ListenerRegistration?
    private var logsListener: ListenerRegistration?
    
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
    }
    
    func stopListening() {
        medsListener?.remove()
        logsListener?.remove()
    }
    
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
