//
//  AppModels.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import Foundation
import FirebaseFirestore

enum ProfileType: String, Codable, CaseIterable {
    case personal = "Personal"
    case caregiver = "Cuidador"
}

enum MedicationStatus: String, Codable, CaseIterable {
    case active = "Activo"
    case paused = "Pausado"
    case finished = "Finalizado"
}

enum DoseStatus: String, Codable, CaseIterable {
    case taken = "Tomada"
    case skipped = "Omitida"
}

struct AppUser: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var email: String
    var profileType: ProfileType
}

struct Medication: Identifiable, Codable {
    @DocumentID var id: String?
    var name: String
    var dose: String
    var frequency: String
    var startDate: Date
    var endDate: Date
    var userId: String
    var status: MedicationStatus
}

struct DoseLog: Identifiable, Codable {
    @DocumentID var id: String?
    var medicationId: String
    var medicationName: String
    var userId: String
    var takenAt: Date
    var status: DoseStatus
}
