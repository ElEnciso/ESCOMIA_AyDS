<%-- 
    Document   : Gestion_medico
    Created on : 25 oct 2026, 3:30:34 p.m.
    Author     : elencios
--%>

<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.ResultSet"%>
<%@page import="conexion.Base"%>
<%@page import="java.util.Random"%>
<%@page import="java.net.URLEncoder"%>
<%
    String[][] actividades = {
        {"Consulta General", "cita-consulta"},
        {"Seguimiento Paciente", "cita-seguimiento"},
        {"Cirugía Programada", "cita-cirugia"},
        {"Atención Urgencias", "cita-urgencias"},
        {"Revisión de Expedientes", "cita-admin"},
        {"Disponible", "cita-libre"},
        {"Disponible", "cita-libre"}
    };

    String[] dias = {"Lunes", "Martes", "Miércoles", "Jueves", "Viernes", "Sábado", "Domingo"};
    Random random = new Random();
%>
<!DOCTYPE html>
<html>
    <head>
        <meta http-equiv="Content-Type" content="text/html; charset=UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Horario</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .cita-link {
                text-decoration: none;
                color: inherit;
                display: block;
            }
            .cita {
                padding: 6px 8px;
                border-radius: 6px;
                font-weight: 600;
                font-size: 12px;
                display: block;
                transition: transform 0.1s ease, filter 0.1s ease;
            }
            .cita:hover {
                transform: scale(1.03);
                filter: brightness(0.95);
            }
            .cita-consulta { background-color: #e0f2fe; color: #0369a1; border-left: 4px solid #0284c7; }
            .cita-seguimiento { background-color: #fef3c7; color: #b45309; border-left: 4px solid #f59e0b; }
            .cita-cirugia { background-color: #fee2e2; color: #b91c1c; border-left: 4px solid #ef4444; }
            .cita-urgencias { background-color: #fce7f3; color: #be185d; border-left: 4px solid #ec4899; }
            .cita-admin { background-color: #f3e8ff; color: #6b21a8; border-left: 4px solid #9333ea; }
            .cita-libre { background-color: #f8fafc; color: #94a3b8; border: 1px dashed #cbd5e1; }
        </style>
    </head>
    <body>
        <header>
            <jsp:include page="navbar.jsp"/>
        </header>
        <main class="container">
            <div class="tittle">
                <h1 class="section-title">Bienvenido Dr. Silas Pietraserón</h1>
                <h2 class="section-title">Horario:</h2>
            </div>
            
            <div class="descripcion card-panel">
                <table id="horario">
                    <thead>
                        <tr>
                            <th>Hora</th>
                            <% for (String diaNombre : dias) { %>
                                <th><%= diaNombre %></th>
                            <% } %>
                        </tr>
                    </thead>
                    <tbody>
                        <% 
                            for (int h = 8; h <= 20; h++) {
                                // Formato directo en 24 horas (ej: "08:00", "13:00", "20:00")
                                String horaFormateada = String.format("%02d:00", h);
                        %>
                            <tr>
                                <td class="columna-hora"><%= horaFormateada %> hrs</td>

                                <% 
                                    for (int dia = 0; dia < dias.length; dia++) {
                                        int idx = random.nextInt(actividades.length);
                                        String nombreCita = actividades[idx][0];
                                        String claseCss = actividades[idx][1];

                                        String urlEdicion = "ejemplo.jsp?dia=" + URLEncoder.encode(dias[dia], "UTF-8")
                                                          + "&hora=" + URLEncoder.encode(horaFormateada, "UTF-8")
                                                          + "&actividad=" + URLEncoder.encode(nombreCita, "UTF-8");
                                %>
                                    <td>
                                        <a href="<%= urlEdicion %>" class="cita-link" title="Editar actividad">
                                            <span class="cita <%= claseCss %>">
                                                <%= nombreCita %>
                                            </span>
                                        </a>
                                    </td>
                                <% 
                                    } 
                                %>
                            </tr>
                        <% 
                            } 
                        %>
                    </tbody>
                </table>
            </div>
        </main>
        <footer class="site-footer">
            <p>&copy; 2026 ElMeroFiloDelBisturi</p>
        </footer>
    </body>
</html>