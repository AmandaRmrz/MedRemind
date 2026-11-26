//
//  AutenticacionViewModel.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import Foundation
import FirebaseAuth
import FirebaseFirestore

@MainActor
class AuthViewModel: ObservableObject {
    @Published var userSession: FirebaseAuth.User?
    @Published var currentUser: AppUser?
    @Published var isLoading = false
    @Published var errorMessage = ""
    @Published var showAlert = false
    
    private let db = Firestore.firestore()
    private var authStateHandle: AuthStateDidChangeListenerHandle?
    
    init() {
        self.userSession = Auth.auth().currentUser
        authStateHandle = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            Task { @MainActor in
                self?.userSession = user
                if let uid = user?.uid {
                    await self?.fetchUserProfile(uid: uid)
                } else {
                    self?.currentUser = nil
                }
            }
        }
    }
    
    func login(email: String, password: String) async {
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanEmail.isEmpty, !password.isEmpty else {
            triggerError("Por favor completa tu correo y contraseña.")
            return
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let result = try await Auth.auth().signIn(withEmail: cleanEmail, password: password)
            self.userSession = result.user
            await fetchUserProfile(uid: result.user.uid)
        } catch {
            triggerError(translateFirebaseError(error))
        }
    }
    
    func register(name: String, email: String, password: String, profileType: ProfileType) async {
        let cleanName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !cleanName.isEmpty, !cleanEmail.isEmpty, !password.isEmpty else {
            triggerError("Todos los campos son obligatorios.")
            return
        }
        guard cleanEmail.contains("@"), cleanEmail.contains(".") else {
            triggerError("Ingresa un correo electrónico válido.")
            return
        }
        guard password.count >= 6 else {
            triggerError("La contraseña debe tener al menos 6 caracteres.")
            return
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let result = try await Auth.auth().createUser(withEmail: cleanEmail, password: password)
            let uid = result.user.uid
            let newUser = AppUser(id: uid, name: cleanName, email: cleanEmail, profileType: profileType)
            
            try db.collection("users").document(uid).setData(from: newUser)
            self.currentUser = newUser
            self.userSession = result.user
        } catch {
            triggerError(translateFirebaseError(error))
        }
    }
    
    func fetchUserProfile(uid: String) async {
        do {
            let snapshot = try await db.collection("users").document(uid).getDocument()
            if let user = try? snapshot.data(as: AppUser.self) {
                self.currentUser = user
            }
        } catch {
            print("Error obteniendo perfil: \(error.localizedDescription)")
        }
    }
    
    func signOut() {
        do {
            try Auth.auth().signOut()
            self.userSession = nil
            self.currentUser = nil
        } catch {
            triggerError("Error al cerrar sesión: \(error.localizedDescription)")
        }
    }
    
    private func translateFirebaseError(_ error: Error) -> String {
        let nsError = error as NSError
        guard let code = AuthErrorCode.Code(rawValue: nsError.code) else {
            return "Ocurrió un error inesperado: \(error.localizedDescription)"
        }
        
        switch code {
        case .emailAlreadyInUse:
            return "Este correo electrónico ya está registrado en otra cuenta."
        case .invalidEmail:
            return "El formato del correo electrónico no es válido."
        case .weakPassword:
            return "La contraseña es muy débil. Debe tener al menos 6 caracteres."
        case .wrongPassword, .invalidCredential:
            return "El correo o la contraseña son incorrectos."
        case .userNotFound:
            return "No existe ninguna cuenta registrada con este correo."
        case .networkError:
            return "Error de conexión. Verifica tu acceso a internet."
        case .tooManyRequests:
            return "Demasiados intentos fallidos. Intenta de nuevo más tarde."
        case .userDisabled:
            return "Esta cuenta ha sido deshabilitada."
        default:
            return "Error de autenticación: \(error.localizedDescription)"
        }
    }
    
    private func triggerError(_ message: String) {
        self.errorMessage = message
        self.showAlert = true
    }
}
