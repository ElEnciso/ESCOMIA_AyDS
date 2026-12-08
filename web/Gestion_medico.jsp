<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, java.time.*, conexion.Base"%>
<%
    String rolActual = (String) session.getAttribute("rol");
    Integer idMedico = (Integer) session.getAttribute("idMedico");
    if (rolActual == null || !"MEDICO".equals(rolActual) || idMedico == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    String nombreMedico = (String) session.getAttribute("nombreUsuario");
    String mensajeExito = null;
    String mensajeError = null;

    Base bd = new Base();
    try {
        bd.conectar();

        if ("POST".equalsIgnoreCase(request.getMethod())) {
            String accion = request.getParameter("accion");

            if ("guardar_horario".equals(accion)) {
                String idDispStr = request.getParameter("idDisponibilidad");
                String idHosStr = request.getParameter("idHospital");
                String fechaStr = request.getParameter("fecha");
                String horaStr = request.getParameter("hora");

                if (idHosStr == null || idHosStr.isEmpty() || fechaStr == null || fechaStr.isEmpty() || horaStr == null || horaStr.isEmpty()) {
                    mensajeError = "Todos los campos (hospital, fecha y hora) son obligatorios.";
                } else {
                    LocalDate fecha = LocalDate.parse(fechaStr);
                    LocalTime hora = LocalTime.parse(horaStr.length() == 5 ? horaStr + ":00" : horaStr);
                    LocalDateTime fechaHora = LocalDateTime.of(fecha, hora);
                    LocalDateTime ahora = LocalDateTime.now();
                    LocalDate limiteMax = LocalDate.now().plusMonths(3);

                    if (fechaHora.isBefore(ahora)) {
                        mensajeError = "No puedes registrar disponibilidad en una fecha u hora que ya pasó.";
                    } else if (fecha.isAfter(limiteMax)) {
                        mensajeError = "No se pueden habilitar horarios con más de 3 meses de anticipación.";
                    } else {
                        int idHospital = Integer.parseInt(idHosStr);
                        if (idDispStr == null || idDispStr.isEmpty()) {
                            // Validar traslape
                            PreparedStatement psTrap = bd.preparar("SELECT idDisponibilidad FROM Disponibilidad WHERE idMedico = ? AND Fecha = ? AND Hora = ?");
                            psTrap.setInt(1, idMedico);
                            psTrap.setDate(2, java.sql.Date.valueOf(fecha));
                            psTrap.setTime(3, java.sql.Time.valueOf(hora));
                            if (psTrap.executeQuery().next()) {
                                mensajeError = "Ya tienes un horario registrado en esa misma fecha y hora (traslape).";
                            } else {
                                PreparedStatement psIns = bd.preparar("INSERT INTO Disponibilidad (idHospital, idMedico, Fecha, Hora, ocupada) VALUES (?, ?, ?, ?, FALSE)");
                                psIns.setInt(1, idHospital);
                                psIns.setInt(2, idMedico);
                                psIns.setDate(3, java.sql.Date.valueOf(fecha));
                                psIns.setTime(4, java.sql.Time.valueOf(hora));
                                psIns.executeUpdate();
                                mensajeExito = "Horario agregado y publicado en tu agenda.";
                            }
                        } else {
                            int idDisp = Integer.parseInt(idDispStr);
                            // Ext 3: Verificar si está ocupada
                            PreparedStatement psCheck = bd.preparar("SELECT ocupada FROM Disponibilidad WHERE idDisponibilidad = ? AND idMedico = ?");
                            psCheck.setInt(1, idDisp);
                            psCheck.setInt(2, idMedico);
                            ResultSet rsC = psCheck.executeQuery();
                            if (rsC.next() && rsC.getBoolean("ocupada")) {
                                mensajeError = "Este horario tiene una cita asignada; primero debe cancelarse la cita antes de modificarlo.";
                            } else {
                                PreparedStatement psTrap = bd.preparar("SELECT idDisponibilidad FROM Disponibilidad WHERE idMedico = ? AND Fecha = ? AND Hora = ? AND idDisponibilidad <> ?");
                                psTrap.setInt(1, idMedico);
                                psTrap.setDate(2, java.sql.Date.valueOf(fecha));
                                psTrap.setTime(3, java.sql.Time.valueOf(hora));
                                psTrap.setInt(4, idDisp);
                                if (psTrap.executeQuery().next()) {
                                    mensajeError = "El horario elegido se traslapa con otro ya registrado.";
                                } else {
                                    PreparedStatement psUpd = bd.preparar("UPDATE Disponibilidad SET idHospital = ?, Fecha = ?, Hora = ? WHERE idDisponibilidad = ? AND idMedico = ?");
                                    psUpd.setInt(1, idHospital);
                                    psUpd.setDate(2, java.sql.Date.valueOf(fecha));
                                    psUpd.setTime(3, java.sql.Time.valueOf(hora));
                                    psUpd.setInt(4, idDisp);
                                    psUpd.setInt(5, idMedico);
                                    psUpd.executeUpdate();
                                    mensajeExito = "Horario actualizado correctamente.";
                                }
                            }
                        }
                    }
                }
            } else if ("eliminar_horario".equals(accion)) {
                int idDisp = Integer.parseInt(request.getParameter("idDisponibilidad"));
                PreparedStatement psCheck = bd.preparar("SELECT ocupada FROM Disponibilidad WHERE idDisponibilidad = ? AND idMedico = ?");
                psCheck.setInt(1, idDisp);
                psCheck.setInt(2, idMedico);
                ResultSet rsC = psCheck.executeQuery();
                if (rsC.next() && rsC.getBoolean("ocupada")) {
                    mensajeError = "No se puede eliminar un horario con cita asignada.";
                } else {
                    PreparedStatement psDel = bd.preparar("DELETE FROM Disponibilidad WHERE idDisponibilidad = ? AND idMedico = ?");
                    psDel.setInt(1, idDisp);
                    psDel.setInt(2, idMedico);
                    psDel.executeUpdate();
                    mensajeExito = "Horario eliminado de tu agenda.";
                }
            }
        }

        String editId = request.getParameter("editId");
        int eIdHos = 0;
        String eFecha = "", eHora = "";
        if (editId != null) {
            PreparedStatement psE = bd.preparar("SELECT * FROM Disponibilidad WHERE idDisponibilidad = ? AND idMedico = ? AND ocupada = FALSE");
            psE.setInt(1, Integer.parseInt(editId));
            psE.setInt(2, idMedico);
            ResultSet rsE = psE.executeQuery();
            if (rsE.next()) {
                eIdHos = rsE.getInt("idHospital");
                eFecha = rsE.getDate("Fecha").toString();
                eHora = rsE.getTime("Hora").toString().substring(0, 5);
            } else {
                editId = null;
                mensajeError = "El horario seleccionado no existe o ya tiene una cita asignada.";
            }
        }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Mi Disponibilidad - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .agenda-grid { display: grid; grid-template-columns: 350px 1fr; gap: 25px; align-items: start; }
            @media (max-width: 900px) { .agenda-grid { grid-template-columns: 1fr; } }
            .form-group { margin-bottom: 14px; }
            .form-group label { display: block; font-weight: bold; color: var(--primary-color); margin-bottom: 5px; }
            .form-control { width: 100%; padding: 9px 12px; border: 1px solid #ccc; border-radius: 6px; box-sizing: border-box; font-size: 0.95rem; }
            .btn-primary { background: var(--primary-color); color: white; border: none; padding: 10px 16px; border-radius: 6px; font-weight: bold; cursor: pointer; width: 100%; }
            .badge { padding: 4px 10px; border-radius: 12px; font-size: 0.8rem; font-weight: bold; }
            .badge-libre { background: #d4edda; color: #155724; }
            .badge-ocupada { background: #fee2e2; color: #b91c1c; }
            .btn-sm { padding: 5px 10px; border-radius: 4px; font-size: 0.85rem; text-decoration: none; border: none; cursor: pointer; font-weight: 600; display: inline-block; }
            .btn-edit { background: #f59e0b; color: white; }
            .btn-del { background: var(--accent-color); color: white; }
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
            .alerta-exito { background: #d4edda; color: #155724; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #28a745; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <h1 class="section-title" style="font-size: 2rem;">Bienvenido Dr(a). <%= nombreMedico %></h1>
                <a href="citas_medico.jsp" class="btn-tel">Ver Citas Programadas</a>
            </div>

            <% if (mensajeError != null) { %>
                <div class="alerta-error"><%= mensajeError %></div>
            <% } %>
            <% if (mensajeExito != null) { %>
                <div class="alerta-exito"><%= mensajeExito %></div>
            <% } %>

            <div class="agenda-grid">
                <div class="card-panel">
                    <h3><%= editId != null ? "Editar Horario" : "Agregar Disponibilidad" %></h3>
                    <form method="POST" action="Gestion_medico.jsp">
                        <input type="hidden" name="accion" value="guardar_horario">
                        <input type="hidden" name="idDisponibilidad" value="<%= editId != null ? editId : "" %>">

                        <div class="form-group">
                            <label>Hospital / Sede:</label>
                            <select name="idHospital" class="form-control" required>
                                <option value="">-- Seleccionar Hospital --</option>
                                <%
                                    ResultSet rsH = bd.consulta("SELECT idHospital, NombreHos, MunicipioDelegacion FROM Hospital ORDER BY NombreHos");
                                    while (rsH.next()) {
                                        int idH = rsH.getInt("idHospital");
                                %>
                                    <option value="<%= idH %>" <%= idH == eIdHos ? "selected" : "" %>><%= rsH.getString("NombreHos") %> (<%= rsH.getString("MunicipioDelegacion") %>)</option>
                                <% } %>
                            </select>
                        </div>

                        <div class="form-group">
                            <label>Fecha:</label>
                            <input type="date" name="fecha" class="form-control" value="<%= eFecha %>" min="<%= LocalDate.now() %>" max="<%= LocalDate.now().plusMonths(3) %>" required>
                        </div>

                        <div class="form-group">
                            <label>Hora:</label>
                            <select name="hora" class="form-control" required>
                                <%
                                    for (int h = 7; h <= 21; h++) {
                                        String hStr = String.format("%02d:00", h);
                                %>
                                    <option value="<%= hStr %>" <%= hStr.equals(eHora) ? "selected" : "" %>><%= hStr %> hrs</option>
                                <% } %>
                            </select>
                        </div>

                        <button type="submit" class="btn-primary"><%= editId != null ? "Guardar Cambios" : "Publicar Horario" %></button>
                        <% if (editId != null) { %>
                            <a href="Gestion_medico.jsp" style="display:block; text-align:center; margin-top:10px;">Cancelar edición</a>
                        <% } %>
                    </form>
                </div>

                <div class="card-panel" style="overflow-x:auto;">
                    <h3>Mi Disponibilidad Registrada</h3>
                    <table>
                        <thead>
                            <tr><th>Fecha</th><th>Hora</th><th>Hospital</th><th>Estado</th><th>Acciones</th></tr>
                        </thead>
                        <tbody>
                            <%
                                PreparedStatement psDisp = bd.preparar(
                                    "SELECT d.*, h.NombreHos FROM Disponibilidad d " +
                                    "JOIN Hospital h ON d.idHospital = h.idHospital " +
                                    "WHERE d.idMedico = ? ORDER BY d.Fecha DESC, d.Hora ASC"
                                );
                                psDisp.setInt(1, idMedico);
                                ResultSet rsD = psDisp.executeQuery();
                                boolean hayHorarios = false;
                                while (rsD.next()) {
                                    hayHorarios = true;
                                    int idD = rsD.getInt("idDisponibilidad");
                                    boolean ocupada = rsD.getBoolean("ocupada");
                            %>
                            <tr>
                                <td><%= rsD.getDate("Fecha") %></td>
                                <td><%= rsD.getTime("Hora").toString().substring(0, 5) %> hrs</td>
                                <td><%= rsD.getString("NombreHos") %></td>
                                <td>
                                    <span class="badge <%= ocupada ? "badge-ocupada" : "badge-libre" %>">
                                        <%= ocupada ? "Con cita asignada" : "Disponible" %>
                                    </span>
                                </td>
                                <td style="white-space: nowrap;">
                                    <% if (!ocupada) { %>
                                        <a href="Gestion_medico.jsp?editId=<%= idD %>" class="btn-sm btn-edit">Editar</a>
                                        <form method="POST" action="Gestion_medico.jsp" style="display:inline;" onsubmit="return confirm('¿Eliminar este horario?');">
                                            <input type="hidden" name="accion" value="eliminar_horario">
                                            <input type="hidden" name="idDisponibilidad" value="<%= idD %>">
                                            <button type="submit" class="btn-sm btn-del">Eliminar</button>
                                        </form>
                                    <% } else { %>
                                        <span style="color:#64748b; font-size:0.85rem;">Bloqueado por cita</span>
                                    <% } %>
                                </td>
                            </tr>
                            <% }
                               if (!hayHorarios) { %>
                                <tr><td colspan="5" style="text-align:center;">Aún no tienes horarios registrados.</td></tr>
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