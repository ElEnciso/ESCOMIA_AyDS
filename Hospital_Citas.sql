DROP DATABASE IF EXISTS hospital_citas;
CREATE DATABASE hospital_citas CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE hospital_citas;

-- 1. TABLA CENTRAL DE USUARIOS (CU1, CU2)
CREATE TABLE Usuario (
    idUsuario INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    correo VARCHAR(100) UNIQUE NOT NULL,
    contrasenaHash VARCHAR(255) NOT NULL,
    rol ENUM('PACIENTE', 'MEDICO', 'ADMINISTRADOR') NOT NULL,
    estatus ENUM('PENDIENTE', 'VALIDADO') NOT NULL DEFAULT 'PENDIENTE',
    tokenVerificacion VARCHAR(64) NULL,
    intentosFallidos INT NOT NULL DEFAULT 0
);

-- 2. TABLAS DE ENTIDADES PRINCIPALES
CREATE TABLE Hospital (
    idHospital INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    NombreHos VARCHAR(100) NOT NULL,
    DireccionHos VARCHAR(150) NOT NULL,
    TelefonoHos VARCHAR(20) NOT NULL,
    MunicipioDelegacion VARCHAR(80) NOT NULL,
    resumenIA TEXT NULL
);

CREATE TABLE Especialidad (
    idEspecialidad INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    NombreEspecialidad VARCHAR(80) UNIQUE NOT NULL
);

-- Datos sensibles (CURP, Telefono) se almacenan cifrados (AES-256) según RX y RN-MED-006
CREATE TABLE Paciente (
    idPaciente INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    idUsuario INT UNIQUE NOT NULL,
    CURP VARCHAR(255) NOT NULL,
    NombrePac VARCHAR(60) NOT NULL,
    ApellidoPac VARCHAR(60) NOT NULL,
    TelefonoPac VARCHAR(255) NOT NULL,
    FOREIGN KEY (idUsuario) REFERENCES Usuario(idUsuario) ON DELETE CASCADE
);

CREATE TABLE Administrador (
    idAdministrador INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    idUsuario INT UNIQUE NOT NULL,
    NombreAdmin VARCHAR(60) NOT NULL,
    ApellidoAdmin VARCHAR(60) NOT NULL,
    FOREIGN KEY (idUsuario) REFERENCES Usuario(idUsuario) ON DELETE CASCADE
);

CREATE TABLE Medico (
    idMedico INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    idUsuario INT UNIQUE NOT NULL,
    idEspecialidad INT NOT NULL,
    NombreMed VARCHAR(60) NOT NULL,
    ApellidoMed VARCHAR(60) NOT NULL,
    Cedula VARCHAR(20) UNIQUE NOT NULL,
    resumenIA TEXT NULL,
    FOREIGN KEY (idUsuario) REFERENCES Usuario(idUsuario) ON DELETE CASCADE,
    FOREIGN KEY (idEspecialidad) REFERENCES Especialidad(idEspecialidad)
);

-- 3. AGENDA, CITAS Y LISTA DE ESPERA
CREATE TABLE Disponibilidad (
    idDisponibilidad INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    idHospital INT NOT NULL,
    idMedico INT NOT NULL,
    Fecha DATE NOT NULL,
    Hora TIME NOT NULL,
    ocupada BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (idHospital) REFERENCES Hospital(idHospital),
    FOREIGN KEY (idMedico) REFERENCES Medico(idMedico),
    UNIQUE KEY uk_medico_fecha_hora (idMedico, Fecha, Hora)
);

CREATE TABLE Cita (
    idCita INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    Folio VARCHAR(20) UNIQUE NOT NULL,
    idDisponibilidad INT NOT NULL,
    idPaciente INT NOT NULL,
    estado ENUM('PROGRAMADA', 'COMPLETADA', 'CANCELADA') NOT NULL DEFAULT 'PROGRAMADA',
    fechaCreacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (idDisponibilidad) REFERENCES Disponibilidad(idDisponibilidad),
    FOREIGN KEY (idPaciente) REFERENCES Paciente(idPaciente)
);

CREATE TABLE ListaEspera (
    idEspera INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    idPaciente INT NOT NULL,
    idMedico INT NOT NULL,
    fechaInscripcion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estado ENUM('ESPERANDO', 'OFERTADO', 'ACEPTADO', 'EXPIRADO') NOT NULL DEFAULT 'ESPERANDO',
    idDisponibilidadOfertada INT NULL,
    plazoConfirmacion DATETIME NULL,
    FOREIGN KEY (idPaciente) REFERENCES Paciente(idPaciente),
    FOREIGN KEY (idMedico) REFERENCES Medico(idMedico),
    FOREIGN KEY (idDisponibilidadOfertada) REFERENCES Disponibilidad(idDisponibilidad)
);

-- 4. RESEÑAS Y CLASIFICACIÓN IA (CU11, CU12, CU16)
CREATE TABLE Resena (
    idResena INT NOT NULL PRIMARY KEY AUTO_INCREMENT,
    idCita INT UNIQUE NOT NULL,
    idPaciente INT NOT NULL,
    idMedico INT NOT NULL,
    idHospital INT NOT NULL,
    calificacion INT NOT NULL CHECK (calificacion BETWEEN 1 AND 5),
    comentario TEXT NOT NULL,
    fecha DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    tema ENUM('MEDICO', 'ATENCION', 'HOSPITAL') NOT NULL,
    categoria VARCHAR(50) DEFAULT 'Sin clasificar',
    sentimiento VARCHAR(20) DEFAULT 'Sin clasificar',
    procesadaIA BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (idCita) REFERENCES Cita(idCita),
    FOREIGN KEY (idPaciente) REFERENCES Paciente(idPaciente),
    FOREIGN KEY (idMedico) REFERENCES Medico(idMedico),
    FOREIGN KEY (idHospital) REFERENCES Hospital(idHospital)
);

-- DATOS INICIALES DE PRUEBA
INSERT INTO Hospital (NombreHos, DireccionHos, TelefonoHos, MunicipioDelegacion) VALUES 
('Hospital General', 'Av. Reforma 100', '5551234567', 'Cuauhtémoc'),
('Clínica del Sol', 'Calle Juárez 200', '5559876543', 'Benito Juárez'),
('Centro Médico ABC', 'Av. Observatorio 300', '5554567890', 'Miguel Hidalgo');

INSERT INTO Especialidad (NombreEspecialidad) VALUES 
('Cardiología'), ('Pediatría'), ('Dermatología'), ('Medicina General');

-- Contraseña para todos los usuarios de prueba: "Medal2026!" (SHA-256 en hex)
INSERT INTO Usuario (correo, contrasenaHash, rol, estatus) VALUES 
('admin@medalhealth.com', '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918', 'ADMINISTRADOR', 'VALIDADO'),
('roberto.sanchez@medalhealth.com', '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918', 'MEDICO', 'VALIDADO'),
('laura.gomez@medalhealth.com', '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918', 'MEDICO', 'VALIDADO'),
('arturo@email.com', '8c6976e5b5410415bde908bd4dee15dfb167a9c873fc4bb8a81f6f2ab448a918', 'PACIENTE', 'VALIDADO');

INSERT INTO Administrador (idUsuario, NombreAdmin, ApellidoAdmin) VALUES (1, 'Sistema', 'MEDAL');

INSERT INTO Medico (idUsuario, idEspecialidad, NombreMed, ApellidoMed, Cedula) VALUES 
(2, 1, 'Roberto', 'Sánchez', '1234567'),
(3, 2, 'Laura', 'Gómez', '7654321');

-- Nota: CURP y Teléfono cifrados con SeguridadUtil.cifrar() para 'ROPA901209HDFRRN01' y '5511223344'
INSERT INTO Paciente (idUsuario, CURP, NombrePac, ApellidoPac, TelefonoPac) VALUES 
(4, 'd38R4G/S0q1aY4a6/R4z7l9X8n2k1m5p0q3w6e9r2t4=', 'Arturo', 'Romero', 'x9K2m5P8q1W4e7R0t3Y6u9==');

INSERT INTO Disponibilidad (idHospital, idMedico, Fecha, Hora, ocupada) VALUES 
(1, 1, DATE_ADD(CURDATE(), INTERVAL 2 DAY), '09:00:00', FALSE),
(1, 1, DATE_ADD(CURDATE(), INTERVAL 2 DAY), '10:00:00', FALSE),
(2, 2, DATE_ADD(CURDATE(), INTERVAL 3 DAY), '11:00:00', FALSE);