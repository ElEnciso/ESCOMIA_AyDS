<%-- 
    Document   : ejemplo
    Created on : 25 oct 2026
    Author     : elencios
--%>
<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.util.Random"%>
<%
    String dia = request.getParameter("dia");
    String horaParam = request.getParameter("hora");
    String actividadActual = request.getParameter("actividad");
    Random rand = new Random();

    if (dia == null) dia = "Lunes";
    if (horaParam == null) horaParam = "08:00";
    if (actividadActual == null) actividadActual = "Consulta General";

    // Normalizar formato de la hora (ej: "8:00" -> "08:00")
    if (horaParam.length() == 4) {
        horaParam = "0" + horaParam;
    }

    // Generar datos aleatorios y no editables del paciente
    String[] pacientes = {
        "María Guadalupe Hernández", 
        "Carlos Mendoza Ruiz", 
        "Ana Valeria Gómez", 
        "Juan Pablo Martínez", 
        "Sofía Ramírez Castro", 
        "Roberto Fernández Silva"
    };
    String[] tiposSangre = {"O+", "A+", "B+", "AB+", "O-", "A-"};
    String telefonoPaciente = "55-" + (1000 + rand.nextInt(9000)) + "-" + (1000 + rand.nextInt(9000));
    String[] motivos = {
        "Dolor abdominal persistente", 
        "Chequeo anual de rutina", 
        "Seguimiento postoperatorio", 
        "Evaluación de presión arterial", 
        "Control de glucosa"
    };

    String nombrePaciente = pacientes[rand.nextInt(pacientes.length)];
    int edadPaciente = 18 + rand.nextInt(55); // 18 a 72 años
    String numExpediente = "EXP-2026-" + (1000 + rand.nextInt(9000));
    String tipoSangre = tiposSangre[rand.nextInt(tiposSangre.length)];
    String motivoConsulta = motivos[rand.nextInt(motivos.length)];
%>
<!DOCTYPE html>
<html>
    <head>
        <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Editar Cita - ElMeroFiloDelBisturi</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .form-card {
                max-width: 580px;
                margin: 0 auto;
            }
            .form-group {
                margin-bottom: 20px;
            }
            .form-group label {
                display: block;
                margin-bottom: 8px;
                font-weight: bold;
                color: var(--primary-color);
                font-size: 0.95rem;
            }
            .form-control {
                width: 100%;
                padding: 10px 14px;
                border: 1px solid #cccccc;
                border-radius: 6px;
                box-sizing: border-box;
                font-size: 1rem;
                font-family: inherit;
                background-color: var(--bg-light);
                color: var(--text-dark);
                transition: border-color 0.3s;
            }
            .form-control:focus {
                outline: none;
                border-color: var(--primary-color);
                background-color: var(--white);
            }

            /* Estilos para campos de solo lectura (Patient Data) */
            .paciente-panel {
                background-color: #f0f7ff;
                border: 1px solid #bbe1fa;
                border-left: 5px solid var(--primary-color);
                border-radius: 6px;
                padding: 16px;
                margin-bottom: 25px;
            }
            .paciente-panel h3 {
                margin-top: 0;
                margin-bottom: 12px;
                font-size: 1.05rem;
                color: var(--primary-color);
                display: flex;
                align-items: center;
                gap: 8px;
            }
            .paciente-grid {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 12px;
            }
            .paciente-field-full {
                grid-column: span 2;
            }
            .form-control-readonly {
                background-color: #e2e8f0;
                color: #475569;
                border-color: #cbd5e1;
                cursor: not-allowed;
                font-weight: 500;
            }

            .acciones-form {
                display: flex;
                gap: 12px;
                margin-top: 30px;
                flex-wrap: wrap;
            }
            .btn-accion {
                flex: 1;
                padding: 12px 18px;
                border: none;
                border-radius: 6px;
                font-weight: bold;
                font-size: 0.95rem;
                cursor: pointer;
                text-align: center;
                text-decoration: none;
                transition: background 0.3s, opacity 0.2s;
            }
            .btn-guardar {
                background-color: var(--primary-color);
                color: var(--white);
            }
            .btn-guardar:hover {
                background-color: #003366;
            }
            .btn-eliminar {
                background-color: var(--accent-color);
                color: var(--white);
            }
            .btn-eliminar:hover {
                background-color: #c0392b;
            }
            .btn-cancelar {
                background-color: #e0e0e0;
                color: var(--text-dark);
            }
            .btn-cancelar:hover {
                background-color: #d0d0d0;
            }
        </style>
    </head>
    <body>
        <header>
            <jsp:include page="navbar.jsp"/>
        </header>
        
        <main class="container">
            <div class="tittle">
                <h1 class="section-title">Editar Actividad Médica</h1>
            </div>

            <div class="card-panel form-card">
                <form action="Gestion_medico.jsp" method="GET" onsubmit="return validarHorario(event)">
                    
                    <!-- Sección de Datos del Paciente (Solo Lectura) -->
                    <div class="paciente-panel">
                        <h3>📋 Expediente del Paciente</h3>
                        <div class="paciente-grid">
                            <div class="form-group paciente-field-full">
                                <label for="pacienteNombre">Nombre del Paciente:</label>
                                <input type="text" id="pacienteNombre" name="pacienteNombre" class="form-control form-control-readonly" value="<%= nombrePaciente %>" readonly>
                            </div>
                            
                            <div class="form-group">
                                <label for="telefonoPaciente">Teléfono de Contacto:</label>
                                <input type="text" id="telefonoPaciente" name="telefonoPaciente" class="form-control form-control-readonly" value="<%= telefonoPaciente %>" readonly>
                            </div>
                            
                            <div class="form-group">
                                <label for="numExpediente">Nº Expediente:</label>
                                <input type="text" id="numExpediente" name="numExpediente" class="form-control form-control-readonly" value="<%= numExpediente %>" readonly>
                            </div>

                            <div class="form-group">
                                <label for="edadPaciente">Edad / Tipo de Sangre:</label>
                                <input type="text" id="edadPaciente" name="edadPaciente" class="form-control form-control-readonly" value="<%= edadPaciente %> años (<%= tipoSangre %>)" readonly>
                            </div>

                            <div class="form-group paciente-field-full" style="margin-bottom: 0;">
                                <label for="motivoConsulta">Motivo registrado:</label>
                                <input type="text" id="motivoConsulta" name="motivoConsulta" class="form-control form-control-readonly" value="<%= motivoConsulta %>" readonly>
                            </div>
                        </div>
                    </div>

                    <!-- Campos Editables de la Cita -->
                    <div class="form-group">
                        <label for="dia">Día de la semana:</label>
                        <select id="dia" name="dia" class="form-control">
                            <% 
                                String[] diasSemana = {"Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"};
                                for (String d : diasSemana) {
                            %>
                                <option value="<%= d %>" <%= d.equalsIgnoreCase(dia) ? "selected" : "" %>><%= d %></option>
                            <% } %>
                        </select>
                    </div>

                    <div class="form-group">
                        <label for="hora">Hora asignada (formato 24h):</label>
                        <select id="hora" name="hora" class="form-control">
                            <% 
                                for (int h = 8; h <= 20; h++) {
                                    String hStr = String.format("%02d:00", h);
                            %>
                                <option value="<%= hStr %>" <%= hStr.equals(horaParam) ? "selected" : "" %>><%= hStr %> hrs</option>
                            <% } %>
                        </select>
                    </div>

                    <div class="form-group">
                        <label for="actividad">Tipo de Actividad:</label>
                        <select id="actividad" name="actividad" class="form-control">
                            <option value="Consulta General" <%= "Consulta General".equals(actividadActual) ? "selected" : "" %>>Consulta General</option>
                            <option value="Seguimiento Paciente" <%= "Seguimiento Paciente".equals(actividadActual) ? "selected" : "" %>>Seguimiento Paciente</option>
                            <option value="Cirugía Programada" <%= "Cirugía Programada".equals(actividadActual) ? "selected" : "" %>>Cirugía Programada</option>
                            <option value="Atención Urgencias" <%= "Atención Urgencias".equals(actividadActual) ? "selected" : "" %>>Atención Urgencias</option>
                            <option value="Revisión de Expedientes" <%= "Revisión de Expedientes".equals(actividadActual) ? "selected" : "" %>>Revisión de Expedientes</option>
                            <option value="Disponible" <%= "Disponible".equals(actividadActual) ? "selected" : "" %>>Disponible (Vacío)</option>
                        </select>
                    </div>

                    <div class="acciones-form">
                        <button type="submit" name="accion" value="guardar" class="btn-accion btn-guardar">Guardar Cambios</button>
                        <button type="submit" name="accion" value="eliminar" class="btn-accion btn-eliminar">Eliminar Cita</button>
                        <a href="Gestion_medico.jsp" class="btn-accion btn-cancelar">Cancelar</a>
                    </div>
                    
                </form>
            </div>
        </main>

        <footer class="site-footer">
            <p>&copy; 2026 ElMeroFiloDelBisturi</p>
        </footer>
    </body>
</html>