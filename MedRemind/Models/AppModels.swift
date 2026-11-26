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

enum AppointmentStatus: String, Codable, CaseIterable {
    case scheduled = "Pendiente"
    case attended = "Asistida"
    case cancelled = "Cancelada"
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
    var morningEndHour: Int = 10
    var morningEndMinute: Int = 0
    
    var takeInNight: Bool = false
    var nightTimeRange: String = "07:00 PM - 10:00 PM"
    var nightEndHour: Int = 22
    var nightEndMinute: Int = 0
    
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
    
    func activeTimeOfDaySlotsRemaining(at now: Date = Date()) -> Int {
        let calendar = Calendar.current
        let currentHour = calendar.component(.hour, from: now)
        let currentMinute = calendar.component(.minute, from: now)
        let currentTotalMinutes = currentHour * 60 + currentMinute
        
        var validSlots = 0
        if takeInMorning {
            let morningLimit = morningEndHour * 60 + morningEndMinute
            if currentTotalMinutes <= morningLimit {
                validSlots += 1
            }
        }
        if takeInNight {
            let nightLimit = nightEndHour * 60 + nightEndMinute
            if currentTotalMinutes <= nightLimit {
                validSlots += 1
            }
        }
        return validSlots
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

struct MedicalAppointment: Identifiable, Codable {
    @DocumentID var id: String?
    var title: String
    var doctorName: String
    var location: String
    var notes: String
    var date: Date
    var userId: String
    var status: AppointmentStatus = .scheduled
}
