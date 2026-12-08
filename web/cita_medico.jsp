<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base, conexion.SeguridadUtil"%>
<%
    String rolActual = (String) session.getAttribute("rol");
    Integer idMedico = (Integer) session.getAttribute("idMedico");
    if (rolActual == null || !"MEDICO".equals(rolActual) || idMedico == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    String mensajeExito = null;
    String mensajeError = null;
    String fechaFiltro = request.getParameter("fechaFiltro") != null ? request.getParameter("fechaFiltro").trim() : "";

    Base bd = new Base();
    try {
        bd.conectar();

        if ("POST".equalsIgnoreCase(request.getMethod()) && "completar_cita".equals(request.getParameter("accion"))) {
            int idCita = Integer.parseInt(request.getParameter("idCita"));
            PreparedStatement psUpd = bd.preparar(
                "UPDATE Cita c JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
                "SET c.estado = 'COMPLETADA' WHERE c.idCita = ? AND d.idMedico = ? AND c.estado = 'PROGRAMADA'"
            );
            psUpd.setInt(1, idCita);
            psUpd.setInt(2, idMedico);
            if (psUpd.executeUpdate() > 0) {
                mensajeExito = "La cita fue marcada como COMPLETADA (asistida). El paciente ya puede publicar su reseña.";
            } else {
                mensajeError = "No se pudo actualizar el estado de la cita.";
            }
        }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Citas Programadas - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .filtro-bar { display: flex; gap: 12px; align-items: flex-end; flex-wrap: wrap; margin-bottom: 20px; }
            .form-control { padding: 8px 12px; border: 1px solid #ccc; border-radius: 6px; font-size: 0.95rem; }
            .btn-filtrar { background: var(--primary-color); color: white; border: none; padding: 9px 18px; border-radius: 6px; font-weight: bold; cursor: pointer; }
            .btn-completar { background: #16a34a; color: white; border: none; padding: 6px 12px; border-radius: 5px; font-weight: 600; cursor: pointer; }
            .badge { padding: 4px 10px; border-radius: 12px; font-size: 0.8rem; font-weight: bold; }
            .st-prog { background: #e0f2fe; color: #0369a1; }
            .st-comp { background: #d4edda; color: #155724; }
            .st-canc { background: #fee2e2; color: #b91c1c; }
            .aviso-legal { background: #fffbeb; border-left: 4px solid #f59e0b; padding: 10px 14px; border-radius: 6px; font-size: 0.9rem; color: #92400e; margin-bottom: 20px; }
            .alerta-exito { background: #d4edda; color: #155724; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #28a745; }
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <h1 class="section-title" style="font-size: 2rem;">Mis Citas Programadas</h1>
                <a href="Gestion_medico.jsp" class="btn-tel">Administrar Disponibilidad</a>
            </div>

            <div class="aviso-legal">
                <strong>Aviso de Alcance (RN-MED-005):</strong> Esta plataforma es exclusivamente para gestión de agenda y control de asistencia. No se emiten recetas ni diagnósticos médicos en el sistema.
            </div>

            <% if (mensajeExito != null) { %><div class="alerta-exito"><%= mensajeExito %></div><% } %>
            <% if (mensajeError != null) { %><div class="alerta-error"><%= mensajeError %></div><% } %>

            <div class="card-panel">
                <form method="GET" action="citas_medico.jsp" class="filtro-bar">
                    <div>
                        <label style="display:block; font-weight:bold; color:var(--primary-color); margin-bottom:4px;">Filtrar por fecha:</label>
                        <input type="date" name="fechaFiltro" class="form-control" value="<%= fechaFiltro %>">
                    </div>
                    <button type="submit" class="btn-filtrar">Filtrar</button>
                    <% if (!fechaFiltro.isEmpty()) { %>
                        <a href="citas_medico.jsp" style="padding: 9px 14px; background:#e2e8f0; border-radius:6px; text-decoration:none; color:#333;">Ver todas</a>
                    <% } %>
                </form>

                <div style="overflow-x:auto;">
                    <table>
                        <thead>
                            <tr><th>Folio</th><th>Paciente</th><th>Teléfono</th><th>Hospital</th><th>Fecha</th><th>Hora</th><th>Estado</th><th>Acción</th></tr>
                        </thead>
                        <tbody>
                            <%
                                String sql = "SELECT c.idCita, c.Folio, c.estado, d.Fecha, d.Hora, h.NombreHos, p.NombrePac, p.ApellidoPac, p.TelefonoPac " +
                                             "FROM Cita c " +
                                             "JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
                                             "JOIN Hospital h ON d.idHospital = h.idHospital " +
                                             "JOIN Paciente p ON c.idPaciente = p.idPaciente " +
                                             "WHERE d.idMedico = ? ";
                                if (!fechaFiltro.isEmpty()) {
                                    sql += "AND d.Fecha = ? ";
                                }
                                sql += "ORDER BY d.Fecha ASC, d.Hora ASC";

                                PreparedStatement ps = bd.preparar(sql);
                                ps.setInt(1, idMedico);
                                if (!fechaFiltro.isEmpty()) {
                                    ps.setDate(2, java.sql.Date.valueOf(fechaFiltro));
                                }

                                ResultSet rs = ps.executeQuery();
                                boolean hayCitas = false;
                                while (rs.next()) {
                                    hayCitas = true;
                                    String estado = rs.getString("estado");
                                    String badgeClass = "PROGRAMADA".equals(estado) ? "st-prog" : ("COMPLETADA".equals(estado) ? "st-comp" : "st-canc");
                                    String telDescifrado = SeguridadUtil.descifrar(rs.getString("TelefonoPac"));
                            %>
                            <tr>
                                <td><strong><%= rs.getString("Folio") %></strong></td>
                                <td><%= rs.getString("NombrePac") %> <%= rs.getString("ApellidoPac") %></td>
                                <td><%= telDescifrado %></td>
                                <td><%= rs.getString("NombreHos") %></td>
                                <td><%= rs.getDate("Fecha") %></td>
                                <td><%= rs.getTime("Hora").toString().substring(0, 5) %> hrs</td>
                                <td><span class="badge <%= badgeClass %>"><%= estado %></span></td>
                                <td>
                                    <% if ("PROGRAMADA".equals(estado)) { %>
                                        <form method="POST" action="citas_medico.jsp" style="display:inline;">
                                            <input type="hidden" name="accion" value="completar_cita">
                                            <input type="hidden" name="idCita" value="<%= rs.getInt("idCita") %>">
                                            <button type="submit" class="btn-completar">Confirmar Asistencia</button>
                                        </form>
                                    <% } else { %>
                                        <span style="color:#64748b; font-size:0.85rem;">Sin acciones</span>
                                    <% } %>
                                </td>
                            </tr>
                            <% }
                               if (!hayCitas) { %>
                                <tr><td colspan="8" style="text-align:center;">No hay citas registradas para los criterios seleccionados.</td></tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>
        </main>
        <footer class="site-footer"><p>&copy; 2026 MEDAL Health</p></footer>
    </body>
</html>
<%
    } catch (Exception ex) {
        out.println("<div style='color:red; padding:20px;'>Error: " + ex.getMessage() + "</div>");
    } finally {
        bd.cierraConexion();
    }
%>