//
//  InicioSesionView.swift
//  MedRemind
//
//  Created by Andrea Amanda Ramirez Diaz on 24/11/26.
//

import SwiftUI

struct AuthView: View {
    @ObservedObject var authVM: AuthViewModel
    
    @State private var isRegisterMode = false
    @State private var name = ""
    @State private var email = ""
    @State private var password = ""
    @State private var profileType: ProfileType = .personal
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                VStack(spacing: 8) {
                    Image(systemName: "pills.circle.fill")
                        .resizable()
                        .frame(width: 80, height: 80)
                        .foregroundStyle(.blue)
                    
                    Text("MedRemind")
                        .font(.largeTitle.bold())
                    Text("Control de medicamentos y tratamientos")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 20)
                
                Picker("Modo", selection: $isRegisterMode) {
                    Text("Iniciar Sesión").tag(false)
                    Text("Registrarse").tag(true)
                }
                .pickerStyle(.segmented)
                
                VStack(spacing: 14) {
                    if isRegisterMode {
                        TextField("Nombre completo", text: $name)
                            .textFieldStyle(.roundedBorder)
                        
                        Picker("Tipo de Perfil", selection: $profileType) {
                            ForEach(ProfileType.allCases, id: \.self) { type in
                                Text(type.rawValue).tag(type)
                            }
                        }
                        .pickerStyle(.menu)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    
                    TextField("Correo electrónico", text: $email)
                        .textFieldStyle(.roundedBorder)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                    
                    SecureField("Contraseña (mín. 6 caracteres)", text: $password)
                        .textFieldStyle(.roundedBorder)
                }
                
                if authVM.isLoading {
                    ProgressView("Conectando...")
                } else {
                    Button {
                        Task {
                            if isRegisterMode {
                                await authVM.register(name: name, email: email, password: password, profileType: profileType)
                            } else {
                                await authVM.login(email: email, password: password)
                            }
                        }
                    } label: {
                        Text(isRegisterMode ? "Crear Cuenta" : "Entrar")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(12)
                    }
                }
                
                Spacer()
            }
            .padding()
            .alert("Aviso", isPresented: $authVM.showAlert) {
                Button("OK", role: .cancel) { }
            } message: {
                Text(authVM.errorMessage)
            }
        }
    }
}
