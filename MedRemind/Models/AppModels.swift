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
    case family = "Familiar / Cuidador"
}

enum MedicationStatus: String, Codable, CaseIterable {
    case active = "Activo"
    case paused = "Pausado"
    case finished = "Finalizado"
}

enum DefaultCategory: String, Codable, CaseIterable {
    case general = "General"
    case pressure = "Presión"
    case pain = "Dolor / Inflamación"
    case infection = "Infección"
    case vitamins = "Vitaminas"
    case chronic = "Crónico"
}

enum DoseStatus: String, Codable, CaseIterable {
    case taken = "Tomada"
    case skipped = "Omitida"
}

struct CustomCategory: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var name: String
    var userId: String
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
    var intervalHours: Int = 8
    var category: String = "General"
    var startDate: Date
    var endDate: Date
    var userId: String
    var status: MedicationStatus
    
    var dailyMaxDoses: Int {
        guard intervalHours > 0 else { return 1 }
        return max(1, 24 / intervalHours)
    }
}

struct DoseLog: Identifiable, Codable {
    @DocumentID var id: String?
    var medicationId: String
    var medicationName: String
    var category: String = "General"
    var userId: String
    var takenAt: Date
    var status: DoseStatus
}
