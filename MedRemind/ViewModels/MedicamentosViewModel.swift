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
    
    func startListening(userId: String) {
        stopListening()
        isLoading = true
        
        medsListener = db.collection("medications")
            .whereField("userId", isEqualTo: userId)
            .addSnapshotListener { [weak self] snapshot, error in
                self?.isLoading = false
                guard let documents = snapshot?.documents else { return }
                self?.medications = documents.compactMap { try? $0.data(as: Medication.self) }
            }
        
        logsListener = db.collection("doseLogs")
            .whereField("userId", isEqualTo: userId)
            .order(by: "takenAt", descending: true)
            .addSnapshotListener { [weak self] snapshot, error in
                guard let documents = snapshot?.documents else { return }
                self?.doseLogs = documents.compactMap { try? $0.data(as: DoseLog.self) }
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
        let newLog = DoseLog(
            medicationId: medId,
            medicationName: medication.name,
            userId: medication.userId,
            takenAt: Date(),
            status: status
        )
        do {
            _ = try db.collection("doseLogs").addDocument(from: newLog)
            alertMessage = "Dosis de \(medication.name) marcada como \(status.rawValue)."
            showAlert = true
        } catch {
            alertMessage = "Error al registrar toma: \(error.localizedDescription)"
            showAlert = true
        }
    }
}
