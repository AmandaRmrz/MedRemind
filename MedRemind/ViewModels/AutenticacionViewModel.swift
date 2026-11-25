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
    
    init() {
        self.userSession = Auth.auth().currentUser
        if let uid = userSession?.uid {
            Task { await fetchUser(uid: uid) }
        }
    }
    
    func login(email: String, password: String) async {
        guard validateFields(email: email, password: password) else { return }
        isLoading = true
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            self.userSession = result.user
            await fetchUser(uid: result.user.uid)
        } catch {
            triggerError(error.localizedDescription)
        }
        isLoading = false
    }
    
    func register(name: String, email: String, password: String, profileType: ProfileType) async {
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty else {
            triggerError("Por favor ingresa tu nombre.")
            return
        }
        guard validateFields(email: email, password: password) else { return }
        
        isLoading = true
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            self.userSession = result.user
            let newUser = AppUser(id: result.user.uid, name: name, email: email, profileType: profileType)
            try db.collection("users").document(result.user.uid).setData(from: newUser)
            self.currentUser = newUser
        } catch {
            triggerError(error.localizedDescription)
        }
        isLoading = false
    }
    
    func fetchUser(uid: String) async {
        do {
            let snapshot = try await db.collection("users").document(uid).getDocument()
            self.currentUser = try snapshot.data(as: AppUser.self)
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
            triggerError(error.localizedDescription)
        }
    }
    
    private func validateFields(email: String, password: String) -> Bool {
        if email.trimmingCharacters(in: .whitespaces).isEmpty || password.isEmpty {
            triggerError("Todos los campos son obligatorios.")
            return false
        }
        if !email.contains("@") || !email.contains(".") {
            triggerError("Ingresa un correo electrónico válido.")
            return false
        }
        if password.count < 6 {
            triggerError("La contraseña debe tener al menos 6 caracteres.")
            return false
        }
        return true
    }
    
    private func triggerError(_ message: String) {
        self.errorMessage = message
        self.showAlert = true
    }
}
