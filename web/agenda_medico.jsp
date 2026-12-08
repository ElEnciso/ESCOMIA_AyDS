<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, java.time.*, java.util.UUID, conexion.Base"%>
<%
    String idMedStr = request.getParameter("idMedico");
    if (idMedStr == null || idMedStr.isEmpty()) {
        response.sendRedirect("medicos.jsp");
        return;
    }
    int idMedico = Integer.parseInt(idMedStr);
    String rolActual = (String) session.getAttribute("rol");
    Integer idPaciente = (Integer) session.getAttribute("idPaciente");

    String fechaFiltro = request.getParameter("fechaFiltro") != null ? request.getParameter("fechaFiltro").trim() : "";
    String mensajeExito = null;
    String mensajeError = null;

    Base bd = new Base();
    try {
        bd.conectar();

        // Expirar ofertas de lista de espera vencidas y reasignar o liberar
        PreparedStatement psExp = bd.preparar(
            "SELECT idEspera, idDisponibilidadOfertada FROM ListaEspera WHERE estado = 'OFERTADO' AND plazoConfirmacion < NOW()"
        );
        ResultSet rsExp = psExp.executeQuery();
        while (rsExp.next()) {
            int idEspVenc = rsExp.getInt("idEspera");
            int idDispLib = rsExp.getInt("idDisponibilidadOfertada");

            PreparedStatement psUpdExp = bd.preparar("UPDATE ListaEspera SET estado = 'EXPIRADO' WHERE idEspera = ?");
            psUpdExp.setInt(1, idEspVenc);
            psUpdExp.executeUpdate();

            // Buscar siguiente en lista de espera FIFO
            PreparedStatement psSig = bd.preparar("SELECT idEspera FROM ListaEspera WHERE idMedico = ? AND estado = 'ESPERANDO' ORDER BY fechaInscripcion ASC LIMIT 1");
            psSig.setInt(1, idMedico);
            ResultSet rsSig = psSig.executeQuery();
            if (rsSig.next()) {
                PreparedStatement psOf = bd.preparar("UPDATE ListaEspera SET estado = 'OFERTADO', idDisponibilidadOfertada = ?, plazoConfirmacion = DATE_ADD(NOW(), INTERVAL 24 HOUR) WHERE idEspera = ?");
                psOf.setInt(1, idDispLib);
                psOf.setInt(2, rsSig.getInt("idEspera"));
                psOf.executeUpdate();
            } else {
                PreparedStatement psLib = bd.preparar("UPDATE Disponibilidad SET ocupada = FALSE WHERE idDisponibilidad = ?");
                psLib.setInt(1, idDispLib);
                psLib.executeUpdate();
            }
        }

        if ("POST".equalsIgnoreCase(request.getMethod())) {
            if (rolActual == null || !"PACIENTE".equals(rolActual) || idPaciente == null) {
                response.sendRedirect("login.jsp");
                return;
            }
            String accion = request.getParameter("accion");

            // =====================================================
            // ACCIÓN 1: AGENDAR CITA CON BLOQUEO ATÓMICO (CU6)
            // =====================================================
            if ("confirmar_cita".equals(accion)) {
                int idDisp = Integer.parseInt(request.getParameter("idDisponibilidad"));
                bd.getConnection().setAutoCommit(false);
                try {
                    PreparedStatement psLock = bd.preparar(
                        "SELECT d.ocupada, d.Fecha, d.Hora FROM Disponibilidad d WHERE d.idDisponibilidad = ? AND d.idMedico = ? FOR UPDATE"
                    );
                    psLock.setInt(1, idDisp);
                    psLock.setInt(2, idMedico);
                    ResultSet rsL = psLock.executeQuery();

                    if (!rsL.next() || rsL.getBoolean("ocupada")) {
                        bd.getConnection().rollback();
                        mensajeError = "Lo sentimos, otro paciente acaba de reservar este horario o ya no está disponible.";
                    } else {
                        PreparedStatement psOcup = bd.preparar("UPDATE Disponibilidad SET ocupada = TRUE WHERE idDisponibilidad = ?");
                        psOcup.setInt(1, idDisp);
                        psOcup.executeUpdate();

                        String folio = "MEDAL-" + UUID.randomUUID().toString().substring(0, 6).toUpperCase();
                        PreparedStatement psCita = bd.preparar("INSERT INTO Cita (Folio, idDisponibilidad, idPaciente, estado) VALUES (?, ?, ?, 'PROGRAMADA')");
                        psCita.setString(1, folio);
                        psCita.setInt(2, idDisp);
                        psCita.setInt(3, idPaciente);
                        psCita.executeUpdate();

                        ResultSet rsKey = psCita.getGeneratedKeys();
                        int idCitaNueva = 0;
                        if (rsKey.next()) idCitaNueva = rsKey.getInt(1);

                        bd.getConnection().commit();
                        bd.getConnection().setAutoCommit(true);
                        response.sendRedirect("comprobante_cita.jsp?idCita=" + idCitaNueva + "&nueva=1");
                        return;
                    }
                } catch (Exception exTx) {
                    if (!bd.getConnection().getAutoCommit()) bd.getConnection().rollback();
                    mensajeError = "Error al reservar la cita: " + exTx.getMessage();
                } finally {
                    bd.getConnection().setAutoCommit(true);
                }
            }

            // =====================================================
            // ACCIÓN 2: UNIRSE A LISTA DE ESPERA (CU10)
            // =====================================================
            else if ("unirse_espera".equals(accion)) {
                PreparedStatement psCheckEsp = bd.preparar(
                    "SELECT idEspera FROM ListaEspera WHERE idPaciente = ? AND idMedico = ? AND estado IN ('ESPERANDO', 'OFERTADO')"
                );
                psCheckEsp.setInt(1, idPaciente);
                psCheckEsp.setInt(2, idMedico);
                if (psCheckEsp.executeQuery().next()) {
                    mensajeError = "Ya te encuentras inscrito en la lista de espera de este especialista.";
                } else {
                    PreparedStatement psInsEsp = bd.preparar(
                        "INSERT INTO ListaEspera (idPaciente, idMedico, estado) VALUES (?, ?, 'ESPERANDO')"
                    );
                    psInsEsp.setInt(1, idPaciente);
                    psInsEsp.setInt(2, idMedico);
                    psInsEsp.executeUpdate();
                    mensajeExito = "Te has unido a la lista de espera. Si se libera un lugar, se te asignará automáticamente por orden de inscripción.";
                }
            }

            // =====================================================
            // ACCIÓN 3: CONFIRMAR O RECHAZAR OFERTA DE LISTA DE ESPERA
            // =====================================================
            else if ("aceptar_oferta".equals(accion)) {
                int idEspera = Integer.parseInt(request.getParameter("idEspera"));
                bd.getConnection().setAutoCommit(false);
                try {
                    PreparedStatement psOf = bd.preparar(
                        "SELECT idDisponibilidadOfertada FROM ListaEspera WHERE idEspera = ? AND idPaciente = ? AND estado = 'OFERTADO' AND plazoConfirmacion >= NOW() FOR UPDATE"
                    );
                    psOf.setInt(1, idEspera);
                    psOf.setInt(2, idPaciente);
                    ResultSet rsO = psOf.executeQuery();
                    if (rsO.next()) {
                        int idDisp = rsO.getInt("idDisponibilidadOfertada");

                        PreparedStatement psUpdEsp = bd.preparar("UPDATE ListaEspera SET estado = 'ACEPTADO' WHERE idEspera = ?");
                        psUpdEsp.setInt(1, idEspera);
                        psUpdEsp.executeUpdate();

                        String folio = "MEDAL-" + UUID.randomUUID().toString().substring(0, 6).toUpperCase();
                        PreparedStatement psCita = bd.preparar("INSERT INTO Cita (Folio, idDisponibilidad, idPaciente, estado) VALUES (?, ?, ?, 'PROGRAMADA')");
                        psCita.setString(1, folio);
                        psCita.setInt(2, idDisp);
                        psCita.setInt(3, idPaciente);
                        psCita.executeUpdate();

                        ResultSet rsKey = psCita.getGeneratedKeys();
                        int idCitaNueva = 0;
                        if (rsKey.next()) idCitaNueva = rsKey.getInt(1);

                        bd.getConnection().commit();
                        bd.getConnection().setAutoCommit(true);
                        response.sendRedirect("comprobante_cita.jsp?idCita=" + idCitaNueva + "&nueva=1");
                        return;
                    } else {
                        bd.getConnection().rollback();
                        mensajeError = "El plazo de confirmación de esta oferta ha vencido.";
                    }
                } catch (Exception exOf) {
                    if (!bd.getConnection().getAutoCommit()) bd.getConnection().rollback();
                    mensajeError = "Error al confirmar oferta: " + exOf.getMessage();
                } finally {
                    bd.getConnection().setAutoCommit(true);
                }
            } else if ("rechazar_oferta".equals(accion)) {
                int idEspera = Integer.parseInt(request.getParameter("idEspera"));
                PreparedStatement psGet = bd.preparar("SELECT idDisponibilidadOfertada FROM ListaEspera WHERE idEspera = ? AND idPaciente = ? AND estado = 'OFERTADO'");
                psGet.setInt(1, idEspera);
                psGet.setInt(2, idPaciente);
                ResultSet rsG = psGet.executeQuery();
                if (rsG.next()) {
                    int idDispLib = rsG.getInt("idDisponibilidadOfertada");
                    PreparedStatement psRech = bd.preparar("UPDATE ListaEspera SET estado = 'EXPIRADO' WHERE idEspera = ?");
                    psRech.setInt(1, idEspera);
                    psRech.executeUpdate();

                    // Pasar al siguiente en lista de espera o liberar
                    PreparedStatement psSig = bd.preparar("SELECT idEspera FROM ListaEspera WHERE idMedico = ? AND estado = 'ESPERANDO' ORDER BY fechaInscripcion ASC LIMIT 1");
                    psSig.setInt(1, idMedico);
                    ResultSet rsSig = psSig.executeQuery();
                    if (rsSig.next()) {
                        PreparedStatement psOf = bd.preparar("UPDATE ListaEspera SET estado = 'OFERTADO', idDisponibilidadOfertada = ?, plazoConfirmacion = DATE_ADD(NOW(), INTERVAL 24 HOUR) WHERE idEspera = ?");
                        psOf.setInt(1, idDispLib);
                        psOf.setInt(2, rsSig.getInt("idEspera"));
                        psOf.executeUpdate();
                    } else {
                        PreparedStatement psLib = bd.preparar("UPDATE Disponibilidad SET ocupada = FALSE WHERE idDisponibilidad = ?");
                        psLib.setInt(1, idDispLib);
                        psLib.executeUpdate();
                    }
                    mensajeExito = "Has rechazado el horario ofertado; el turno se ha transferido automáticamente.";
                }
            }
        }

        // Consultar datos del médico
        PreparedStatement psMed = bd.preparar(
            "SELECT m.*, e.NombreEspecialidad FROM Medico m JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad WHERE m.idMedico = ?"
        );
        psMed.setInt(1, idMedico);
        ResultSet rsMed = psMed.executeQuery();
        if (!rsMed.next()) {
            response.sendRedirect("medicos.jsp");
            return;
        }
        String nombreCompletoMed = "Dr(a). " + rsMed.getString("NombreMed") + " " + rsMed.getString("ApellidoMed");
        String especialidadMed = rsMed.getString("NombreEspecialidad");
        String cedulaMed = rsMed.getString("Cedula");
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Agenda - <%= nombreCompletoMed %></title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
            .alerta-exito { background: #d4edda; color: #155724; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #28a745; }
            .oferta-box { background: #fef3c7; border: 1px solid #f59e0b; border-left: 5px solid #d97706; padding: 16px; border-radius: 8px; margin-bottom: 20px; }
            .btn-agendar { background: #16a34a; color: white; border: none; padding: 8px 16px; border-radius: 6px; font-weight: bold; cursor: pointer; }
            .btn-agendar:hover { background: #15803d; }
            .btn-espera { background: #f59e0b; color: white; border: none; padding: 11px 20px; border-radius: 6px; font-weight: bold; cursor: pointer; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <div>
                    <h1 class="section-title" style="font-size: 1.9rem;"><%= nombreCompletoMed %></h1>
                    <p style="margin:4px 0 0 0; color:var(--text-light);"><strong>Especialidad:</strong> <%= especialidadMed %> | <strong>Cédula:</strong> <%= cedulaMed %></p>
                </div>
                <a href="resenas.jsp?tipo=medico&id=<%= idMedico %>" class="btn-tel">Ver Reseñas</a>
            </div>

            <% if (mensajeError != null) { %><div class="alerta-error"><%= mensajeError %></div><% } %>
            <% if (mensajeExito != null) { %><div class="alerta-exito"><%= mensajeExito %></div><% } %>

            <%-- Verificar si el paciente logueado tiene una oferta activa en lista de espera --%>
            <% if (idPaciente != null) {
                PreparedStatement psMiOf = bd.preparar(
                    "SELECT le.idEspera, le.plazoConfirmacion, d.Fecha, d.Hora, h.NombreHos " +
                    "FROM ListaEspera le JOIN Disponibilidad d ON le.idDisponibilidadOfertada = d.idDisponibilidad " +
                    "JOIN Hospital h ON d.idHospital = h.idHospital " +
                    "WHERE le.idPaciente = ? AND le.idMedico = ? AND le.estado = 'OFERTADO'"
                );
                psMiOf.setInt(1, idPaciente);
                psMiOf.setInt(2, idMedico);
                ResultSet rsMiOf = psMiOf.executeQuery();
                if (rsMiOf.next()) {
            %>
                <div class="oferta-box">
                    <h3 style="margin-top:0; color:#92400e;">¡Se liberó un lugar en tu lista de espera!</h3>
                    <p>Tienes reservado temporalmente el horario del <strong><%= rsMiOf.getDate("Fecha") %></strong> a las <strong><%= rsMiOf.getTime("Hora").toString().substring(0,5) %> hrs</strong> en <strong><%= rsMiOf.getString("NombreHos") %></strong>.</p>
                    <p style="font-size:0.9rem;">Plazo límite para confirmar: <strong><%= rsMiOf.getTimestamp("plazoConfirmacion") %></strong></p>
                    <form method="POST" action="agenda_medico.jsp?idMedico=<%= idMedico %>" style="display:inline;">
                        <input type="hidden" name="accion" value="aceptar_oferta">
                        <input type="hidden" name="idEspera" value="<%= rsMiOf.getInt("idEspera") %>">
                        <button type="submit" class="btn-agendar">Confirmar Cita Ahora</button>
                    </form>
                    <form method="POST" action="agenda_medico.jsp?idMedico=<%= idMedico %>" style="display:inline; margin-left:10px;">
                        <input type="hidden" name="accion" value="rechazar_oferta">
                        <input type="hidden" name="idEspera" value="<%= rsMiOf.getInt("idEspera") %>">
                        <button type="submit" style="background:#dc2626; color:white; border:none; padding:8px 14px; border-radius:6px; cursor:pointer;">Rechazar</button>
                    </form>
                </div>
            <%  }
               } %>

            <div class="card-panel">
                <form method="GET" action="agenda_medico.jsp" style="display:flex; gap:12px; align-items:flex-end; margin-bottom:20px; flex-wrap:wrap;">
                    <input type="hidden" name="idMedico" value="<%= idMedico %>">
                    <div>
                        <label style="display:block; font-weight:bold; color:var(--primary-color); margin-bottom:4px;">Filtrar por fecha:</label>
                        <input type="date" name="fechaFiltro" value="<%= fechaFiltro %>" min="<%= LocalDate.now() %>" max="<%= LocalDate.now().plusMonths(3) %>" style="padding:8px; border:1px solid #ccc; border-radius:6px;">
                    </div>
                    <button type="submit" class="btn-tel" style="border:none; cursor:pointer;">Actualizar Agenda</button>
                    <% if (!fechaFiltro.isEmpty()) { %>
                        <a href="agenda_medico.jsp?idMedico=<%= idMedico %>" style="padding:9px 14px; background:#e2e8f0; border-radius:6px; text-decoration:none; color:#333;">Ver todas las fechas</a>
                    <% } %>
                </form>

                <table>
                    <thead>
                        <tr><th>Fecha</th><th>Hora</th><th>Hospital / Sede</th><th>Dirección</th><th>Acción</th></tr>
                    </thead>
                    <tbody>
                        <%
                            String sqlDisp = "SELECT d.idDisponibilidad, d.Fecha, d.Hora, h.NombreHos, h.DireccionHos, h.MunicipioDelegacion " +
                                             "FROM Disponibilidad d JOIN Hospital h ON d.idHospital = h.idHospital " +
                                             "WHERE d.idMedico = ? AND d.ocupada = FALSE " +
                                             "AND TIMESTAMP(d.Fecha, d.Hora) > NOW() " +
                                             "AND d.Fecha <= DATE_ADD(CURDATE(), INTERVAL 3 MONTH) ";
                            if (!fechaFiltro.isEmpty()) sqlDisp += "AND d.Fecha = ? ";
                            sqlDisp += "ORDER BY d.Fecha ASC, d.Hora ASC";

                            PreparedStatement psD = bd.preparar(sqlDisp);
                            psD.setInt(1, idMedico);
                            if (!fechaFiltro.isEmpty()) psD.setDate(2, java.sql.Date.valueOf(fechaFiltro));

                            ResultSet rsD = psD.executeQuery();
                            boolean hayDisponibles = false;
                            while (rsD.next()) {
                                hayDisponibles = true;
                                int idDisp = rsD.getInt("idDisponibilidad");
                                String fStr = rsD.getDate("Fecha").toString();
                                String hStr = rsD.getTime("Hora").toString().substring(0, 5);
                                String hospNombre = rsD.getString("NombreHos");
                        %>
                        <tr>
                            <td><strong><%= fStr %></strong></td>
                            <td><%= hStr %> hrs</td>
                            <td><%= hospNombre %></td>
                            <td><%= rsD.getString("DireccionHos") %>, <%= rsD.getString("MunicipioDelegacion") %></td>
                            <td>
                                <% if ("PACIENTE".equals(rolActual) && idPaciente != null) { %>
                                    <form method="POST" action="agenda_medico.jsp?idMedico=<%= idMedico %>"
                                          onsubmit="return confirm('Resumen de cita:\nMédico: <%= nombreCompletoMed %>\nHospital: <%= hospNombre %>\nFecha: <%= fStr %> a las <%= hStr %> hrs\n\n¿Deseas confirmar esta cita?');">
                                        <input type="hidden" name="accion" value="confirmar_cita">
                                        <input type="hidden" name="idDisponibilidad" value="<%= idDisp %>">
                                        <button type="submit" class="btn-agendar">Agendar Cita</button>
                                    </form>
                                <% } else if (rolActual == null) { %>
                                    <a href="login.jsp" style="color:var(--primary-color); font-weight:bold;">Inicia sesión para agendar</a>
                                <% } else { %>
                                    <span style="color:#64748b; font-size:0.85rem;">Solo pacientes</span>
                                <% } %>
                            </td>
                        </tr>
                        <% } %>
                    </tbody>
                </table>

                <% if (!hayDisponibles) { %>
                    <div style="text-align:center; padding: 25px; background:#f8fafc; border-radius:8px;">
                        <p style="font-size:1.05rem; margin-bottom:15px;">Este especialista no tiene horarios disponibles en este momento.</p>
                        <% if ("PACIENTE".equals(rolActual) && idPaciente != null) { %>
                            <form method="POST" action="agenda_medico.jsp?idMedico=<%= idMedico %>"
                                  onsubmit="return confirm('¿Deseas inscribirte en la lista de espera de <%= nombreCompletoMed %>?');">
                                <input type="hidden" name="accion" value="unirse_espera">
                                <button type="submit" class="btn-espera">Unirme a la Lista de Espera</button>
                            </form>
                        <% } else if (rolActual == null) { %>
                            <a href="login.jsp" class="btn-tel" style="display:inline-block;">Inicia sesión para unirte a la lista de espera</a>
                        <% } %>
                    </div>
                <% } %>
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