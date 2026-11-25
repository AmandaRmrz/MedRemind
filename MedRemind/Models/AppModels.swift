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

enum ScheduleType: String, Codable, CaseIterable {
    case interval = "Cada ciertas horas"
    case timeOfDay = "Momento del día"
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
    var scheduleType: ScheduleType = .interval
    var intervalHours: Int = 8
    var takeInMorning: Bool = false
    var morningTimeRange: String = "07:00 AM - 10:00 AM"
    var takeInNight: Bool = false
    var nightTimeRange: String = "07:00 PM - 10:00 PM"
    var category: String = "General"
    var startDate: Date
    var endDate: Date
    var userId: String
    var status: MedicationStatus
    
    var dailyMaxDoses: Int {
        if scheduleType == .timeOfDay {
            let count = (takeInMorning ? 1 : 0) + (takeInNight ? 1 : 0)
            return max(1, count)
        }
        guard intervalHours > 0 else { return 1 }
        return max(1, 24 / intervalHours)
    }
    
    var scheduleSummary: String {
        if scheduleType == .timeOfDay {
            if takeInMorning && takeInNight {
                return "Mañana (\(morningTimeRange)) y Noche (\(nightTimeRange))"
            } else if takeInMorning {
                return "Mañana (\(morningTimeRange))"
            } else if takeInNight {
                return "Noche (\(nightTimeRange))"
            }
        }
        return "Cada \(intervalHours) \(intervalHours == 1 ? "hr" : "hrs") (\(dailyMaxDoses)/día)"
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
