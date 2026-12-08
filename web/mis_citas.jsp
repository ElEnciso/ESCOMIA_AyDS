<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base"%>
<%
    String rolActual = (String) session.getAttribute("rol");
    Integer idPaciente = (Integer) session.getAttribute("idPaciente");
    if (rolActual == null || !"PACIENTE".equals(rolActual) || idPaciente == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    String mensajeExito = null;
    String mensajeError = null;

    Base bd = new Base();
    try {
        bd.conectar();

        if ("POST".equalsIgnoreCase(request.getMethod())) {
            String accion = request.getParameter("accion");

            // =====================================================
            // ACCIÓN 1: CANCELAR CITA + REASIGNACIÓN FIFO (CU9 / RN-MED-003)
            // =====================================================
            if ("cancelar_cita".equals(accion)) {
                int idCita = Integer.parseInt(request.getParameter("idCita"));
                bd.getConnection().setAutoCommit(false);
                try {
                    PreparedStatement psInfo = bd.preparar(
                        "SELECT c.idDisponibilidad, d.idMedico FROM Cita c " +
                        "JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
                        "WHERE c.idCita = ? AND c.idPaciente = ? AND c.estado = 'PROGRAMADA' FOR UPDATE"
                    );
                    psInfo.setInt(1, idCita);
                    psInfo.setInt(2, idPaciente);
                    ResultSet rsI = psInfo.executeQuery();

                    if (!rsI.next()) {
                        bd.getConnection().rollback();
                        mensajeError = "La cita no se puede cancelar porque ya fue atendida o cancelada previamente.";
                    } else {
                        int idDispLiberada = rsI.getInt("idDisponibilidad");
                        int idMedico = rsI.getInt("idMedico");

                        PreparedStatement psCanc = bd.preparar("UPDATE Cita SET estado = 'CANCELADA' WHERE idCita = ?");
                        psCanc.setInt(1, idCita);
                        psCanc.executeUpdate();

                        // RN-MED-003: Verificar lista de espera FIFO
                        PreparedStatement psEspera = bd.preparar(
                            "SELECT idEspera FROM ListaEspera WHERE idMedico = ? AND estado = 'ESPERANDO' ORDER BY fechaInscripcion ASC LIMIT 1 FOR UPDATE"
                        );
                        psEspera.setInt(1, idMedico);
                        ResultSet rsEsp = psEspera.executeQuery();

                        if (rsEsp.next()) {
                            int idEsperaSig = rsEsp.getInt("idEspera");
                            // Retener horario (ocupada = TRUE) y ofertarlo al primer paciente en lista de espera
                            PreparedStatement psOfertar = bd.preparar(
                                "UPDATE ListaEspera SET estado = 'OFERTADO', idDisponibilidadOfertada = ?, plazoConfirmacion = DATE_ADD(NOW(), INTERVAL 24 HOUR) WHERE idEspera = ?"
                            );
                            psOfertar.setInt(1, idDispLiberada);
                            psOfertar.setInt(2, idEsperaSig);
                            psOfertar.executeUpdate();
                            mensajeExito = "Cita cancelada. El lugar liberado fue asignado automáticamente al siguiente paciente en lista de espera.";
                        } else {
                            // Liberar horario al público
                            PreparedStatement psLib = bd.preparar("UPDATE Disponibilidad SET ocupada = FALSE WHERE idDisponibilidad = ?");
                            psLib.setInt(1, idDispLiberada);
                            psLib.executeUpdate();
                            mensajeExito = "Cita cancelada correctamente y horario liberado en la agenda.";
                        }
                        bd.getConnection().commit();
                    }
                } catch (Exception exC) {
                    if (!bd.getConnection().getAutoCommit()) bd.getConnection().rollback();
                    mensajeError = "Error al cancelar la cita: " + exC.getMessage();
                } finally {
                    bd.getConnection().setAutoCommit(true);
                }
            }

            // =====================================================
            // ACCIÓN 2: REPROGRAMAR CITA (CU8 / RN-MED-004)
            // =====================================================
            else if ("confirmar_reprogramacion".equals(accion)) {
                int idCita = Integer.parseInt(request.getParameter("idCita"));
                int idNuevaDisp = Integer.parseInt(request.getParameter("idNuevaDisponibilidad"));

                bd.getConnection().setAutoCommit(false);
                try {
                    PreparedStatement psActual = bd.preparar(
                        "SELECT c.idDisponibilidad, d.idMedico FROM Cita c " +
                        "JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
                        "WHERE c.idCita = ? AND c.idPaciente = ? AND c.estado = 'PROGRAMADA' FOR UPDATE"
                    );
                    psActual.setInt(1, idCita);
                    psActual.setInt(2, idPaciente);
                    ResultSet rsAct = psActual.executeQuery();

                    PreparedStatement psNuevo = bd.preparar("SELECT ocupada FROM Disponibilidad WHERE idDisponibilidad = ? FOR UPDATE");
                    psNuevo.setInt(1, idNuevaDisp);
                    ResultSet rsNvo = psNuevo.executeQuery();

                    if (!rsAct.next()) {
                        bd.getConnection().rollback();
                        mensajeError = "La cita original ya no puede modificarse.";
                    } else if (!rsNvo.next() || rsNvo.getBoolean("ocupada")) {
                        bd.getConnection().rollback();
                        mensajeError = "El nuevo horario seleccionado ya fue ocupado por otro paciente. Elige otro horario.";
                    } else {
                        int idDispAnterior = rsAct.getInt("idDisponibilidad");
                        int idMedico = rsAct.getInt("idMedico");

                        // Ocupar nuevo horario y actualizar cita
                        PreparedStatement psOcupNuevo = bd.preparar("UPDATE Disponibilidad SET ocupada = TRUE WHERE idDisponibilidad = ?");
                        psOcupNuevo.setInt(1, idNuevaDisp);
                        psOcupNuevo.executeUpdate();

                        PreparedStatement psUpdCita = bd.preparar("UPDATE Cita SET idDisponibilidad = ? WHERE idCita = ?");
                        psUpdCita.setInt(1, idNuevaDisp);
                        psUpdCita.setInt(2, idCita);
                        psUpdCita.executeUpdate();

                        // Reasignar horario anterior a lista de espera FIFO o liberarlo
                        PreparedStatement psEspera = bd.preparar(
                            "SELECT idEspera FROM ListaEspera WHERE idMedico = ? AND estado = 'ESPERANDO' ORDER BY fechaInscripcion ASC LIMIT 1 FOR UPDATE"
                        );
                        psEspera.setInt(1, idMedico);
                        ResultSet rsEsp = psEspera.executeQuery();
                        if (rsEsp.next()) {
                            PreparedStatement psOf = bd.preparar(
                                "UPDATE ListaEspera SET estado = 'OFERTADO', idDisponibilidadOfertada = ?, plazoConfirmacion = DATE_ADD(NOW(), INTERVAL 24 HOUR) WHERE idEspera = ?"
                            );
                            psOf.setInt(1, idDispAnterior);
                            psOf.setInt(2, rsEsp.getInt("idEspera"));
                            psOf.executeUpdate();
                        } else {
                            PreparedStatement psLib = bd.preparar("UPDATE Disponibilidad SET ocupada = FALSE WHERE idDisponibilidad = ?");
                            psLib.setInt(1, idDispAnterior);
                            psLib.executeUpdate();
                        }

                        bd.getConnection().commit();
                        mensajeExito = "Cita reprogramada exitosamente. Tu comprobante ya refleja el nuevo horario.";
                    }
                } catch (Exception exR) {
                    if (!bd.getConnection().getAutoCommit()) bd.getConnection().rollback();
                    mensajeError = "Error al reprogramar la cita: " + exR.getMessage();
                } finally {
                    bd.getConnection().setAutoCommit(true);
                }
            }
        }

        String repIdStr = request.getParameter("reprogramarId");
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Mis Citas - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
            .alerta-exito { background: #d4edda; color: #155724; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #28a745; }
            .badge { padding: 4px 10px; border-radius: 12px; font-size: 0.8rem; font-weight: bold; }
            .st-prog { background: #e0f2fe; color: #0369a1; }
            .st-comp { background: #d4edda; color: #155724; }
            .st-canc { background: #fee2e2; color: #b91c1c; }
            .btn-sm { padding: 6px 10px; border-radius: 5px; font-size: 0.82rem; text-decoration: none; border: none; cursor: pointer; font-weight: 600; display: inline-block; }
            .btn-comp { background: var(--primary-color); color: white; }
            .btn-rep { background: #f59e0b; color: white; }
            .btn-canc { background: var(--accent-color); color: white; }
            .btn-res { background: #0ea5e9; color: white; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <h1 class="section-title" style="font-size: 2rem;">Mis Citas Médicas</h1>
                <a href="medicos.jsp" class="btn-tel">Agendar Nueva Cita</a>
            </div>

            <% if (mensajeError != null) { %><div class="alerta-error"><%= mensajeError %></div><% } %>
            <% if (mensajeExito != null) { %><div class="alerta-exito"><%= mensajeExito %></div><% } %>

            <%-- Panel de Reprogramación (CU8) si el usuario hizo clic en Reprogramar --%>
            <% if (repIdStr != null && !repIdStr.isEmpty()) {
                int idCitaRep = Integer.parseInt(repIdStr);
                PreparedStatement psRepInfo = bd.preparar(
                    "SELECT c.idCita, c.Folio, d.idMedico, d.Fecha, d.Hora, m.NombreMed, m.ApellidoMed " +
                    "FROM Cita c JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
                    "JOIN Medico m ON d.idMedico = m.idMedico " +
                    "WHERE c.idCita = ? AND c.idPaciente = ? AND c.estado = 'PROGRAMADA'"
                );
                psRepInfo.setInt(1, idCitaRep);
                psRepInfo.setInt(2, idPaciente);
                ResultSet rsRI = psRepInfo.executeQuery();
                if (rsRI.next()) {
                    int idMedRep = rsRI.getInt("idMedico");
            %>
                <div class="card-panel" style="border-left: 5px solid #f59e0b; background: #fffbeb;">
                    <h3 style="margin-top:0; color:#92400e;">Reprogramar Cita (<%= rsRI.getString("Folio") %>)</h3>
                    <p>Cita actual con <strong>Dr(a). <%= rsRI.getString("NombreMed") %> <%= rsRI.getString("ApellidoMed") %></strong> el <strong><%= rsRI.getDate("Fecha") %></strong> a las <strong><%= rsRI.getTime("Hora").toString().substring(0,5) %> hrs</strong>.</p>
                    <%
                        PreparedStatement psOtros = bd.preparar(
                            "SELECT d.idDisponibilidad, d.Fecha, d.Hora, h.NombreHos FROM Disponibilidad d " +
                            "JOIN Hospital h ON d.idHospital = h.idHospital " +
                            "WHERE d.idMedico = ? AND d.ocupada = FALSE AND TIMESTAMP(d.Fecha, d.Hora) > NOW() " +
                            "ORDER BY d.Fecha ASC, d.Hora ASC"
                        );
                        psOtros.setInt(1, idMedRep);
                        ResultSet rsOtros = psOtros.executeQuery();
                        if (rsOtros.next()) {
                    %>
                        <form method="POST" action="mis_citas.jsp" onsubmit="return confirm('¿Confirmas el cambio de horario para esta cita?');">
                            <input type="hidden" name="accion" value="confirmar_reprogramacion">
                            <input type="hidden" name="idCita" value="<%= idCitaRep %>">
                            <div style="margin-bottom:12px;">
                                <label style="font-weight:bold; display:block; margin-bottom:5px;">Selecciona el nuevo horario disponible:</label>
                                <select name="idNuevaDisponibilidad" style="padding:10px; border-radius:6px; border:1px solid #ccc; width:100%; max-width:450px;" required>
                                    <% do { %>
                                        <option value="<%= rsOtros.getInt("idDisponibilidad") %>">
                                            <%= rsOtros.getDate("Fecha") %> — <%= rsOtros.getTime("Hora").toString().substring(0,5) %> hrs (<%= rsOtros.getString("NombreHos") %>)
                                        </option>
                                    <% } while (rsOtros.next()); %>
                                </select>
                            </div>
                            <button type="submit" class="btn-sm btn-rep" style="padding:10px 18px; font-size:0.95rem;">Confirmar Cambio</button>
                            <a href="mis_citas.jsp" style="margin-left:10px; color:#333;">Cancelar</a>
                        </form>
                    <% } else { %>
                        <p>El especialista no tiene otros horarios disponibles en este momento. <a href="agenda_medico.jsp?idMedico=<%= idMedRep %>">Ir a lista de espera</a></p>
                    <% } %>
                </div>
            <%  }
               } %>

            <div class="card-panel" style="overflow-x:auto;">
                <table>
                    <thead>
                        <tr><th>Folio</th><th>Médico</th><th>Especialidad</th><th>Hospital</th><th>Fecha y Hora</th><th>Estado</th><th>Acciones</th></tr>
                    </thead>
                    <tbody>
                        <%
                            PreparedStatement psCitas = bd.preparar(
                                "SELECT c.idCita, c.Folio, c.estado, d.Fecha, d.Hora, " +
                                "m.idMedico, m.NombreMed, m.ApellidoMed, e.NombreEspecialidad, h.NombreHos, r.idResena " +
                                "FROM Cita c " +
                                "JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
                                "JOIN Medico m ON d.idMedico = m.idMedico " +
                                "JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad " +
                                "JOIN Hospital h ON d.idHospital = h.idHospital " +
                                "LEFT JOIN Resena r ON c.idCita = r.idCita " +
                                "WHERE c.idPaciente = ? ORDER BY d.Fecha DESC, d.Hora DESC"
                            );
                            psCitas.setInt(1, idPaciente);
                            ResultSet rs = psCitas.executeQuery();
                            boolean hayCitas = false;
                            while (rs.next()) {
                                hayCitas = true;
                                int idC = rs.getInt("idCita");
                                String estado = rs.getString("estado");
                                String badgeClass = "PROGRAMADA".equals(estado) ? "st-prog" : ("COMPLETADA".equals(estado) ? "st-comp" : "st-canc");
                                boolean yaResenada = rs.getObject("idResena") != null;
                        %>
                        <tr>
                            <td><strong><%= rs.getString("Folio") %></strong></td>
                            <td>Dr(a). <%= rs.getString("NombreMed") %> <%= rs.getString("ApellidoMed") %></td>
                            <td><%= rs.getString("NombreEspecialidad") %></td>
                            <td><%= rs.getString("NombreHos") %></td>
                            <td><%= rs.getDate("Fecha") %> — <%= rs.getTime("Hora").toString().substring(0,5) %> hrs</td>
                            <td><span class="badge <%= badgeClass %>"><%= estado %></span></td>
                            <td style="white-space: nowrap;">
                                <a href="comprobante_cita.jsp?idCita=<%= idC %>" class="btn-sm btn-comp">Comprobante</a>
                                <% if ("PROGRAMADA".equals(estado)) { %>
                                    <a href="mis_citas.jsp?reprogramarId=<%= idC %>" class="btn-sm btn-rep">Reprogramar</a>
                                    <form method="POST" action="mis_citas.jsp" style="display:inline;"
                                          onsubmit="return confirm('¿Seguro que deseas cancelar esta cita? Esta acción no se puede deshacer.');">
                                        <input type="hidden" name="accion" value="cancelar_cita">
                                        <input type="hidden" name="idCita" value="<%= idC %>">
                                        <button type="submit" class="btn-sm btn-canc">Cancelar</button>
                                    </form>
                                <% } else if ("COMPLETADA".equals(estado)) { %>
                                    <a href="publicar_resena.jsp?idCita=<%= idC %>" class="btn-sm btn-res">
                                        <%= yaResenada ? "Editar Reseña" : "Escribir Reseña" %>
                                    </a>
                                <% } %>
                            </td>
                        </tr>
                        <% }
                           if (!hayCitas) { %>
                            <tr><td colspan="7" style="text-align:center;">Aún no tienes citas registradas.</td></tr>
                        <% } %>
                    </tbody>
                </table>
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