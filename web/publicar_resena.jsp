<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base, conexion.GeminiService"%>
<%
    String rolActual = (String) session.getAttribute("rol");
    Integer idPaciente = (Integer) session.getAttribute("idPaciente");
    if (rolActual == null || !"PACIENTE".equals(rolActual) || idPaciente == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    String idCitaStr = request.getParameter("idCita");
    if (idCitaStr == null || idCitaStr.isEmpty()) {
        response.sendRedirect("mis_citas.jsp");
        return;
    }
    int idCita = Integer.parseInt(idCitaStr);

    String mensajeError = null;
    String mensajeExito = null;

    Base bd = new Base();
    try {
        bd.conectar();

        // RN-MED-001: Verificar que la cita pertenezca al paciente y esté COMPLETADA
        PreparedStatement psCita = bd.preparar(
            "SELECT c.idCita, c.Folio, c.estado, d.Fecha, d.idMedico, d.idHospital, " +
            "m.NombreMed, m.ApellidoMed, e.NombreEspecialidad, h.NombreHos " +
            "FROM Cita c " +
            "JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
            "JOIN Medico m ON d.idMedico = m.idMedico " +
            "JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad " +
            "JOIN Hospital h ON d.idHospital = h.idHospital " +
            "WHERE c.idCita = ? AND c.idPaciente = ?"
        );
        psCita.setInt(1, idCita);
        psCita.setInt(2, idPaciente);
        ResultSet rsC = psCita.executeQuery();

        if (!rsC.next() || !"COMPLETADA".equals(rsC.getString("estado"))) {
            response.sendRedirect("mis_citas.jsp");
            return;
        }

        int idMedico = rsC.getInt("idMedico");
        int idHospital = rsC.getInt("idHospital");
        String folio = rsC.getString("Folio");
        String nombreMed = "Dr(a). " + rsC.getString("NombreMed") + " " + rsC.getString("ApellidoMed");
        String nombreHos = rsC.getString("NombreHos");
        String fechaCita = rsC.getDate("Fecha").toString();

        // Verificar si ya existe una reseña para esta cita (permite edición según RF)
        int idResenaExistente = 0;
        int califActual = 5;
        String temaActual = "MEDICO";
        String comentarioActual = "";

        PreparedStatement psExist = bd.preparar("SELECT * FROM Resena WHERE idCita = ?");
        psExist.setInt(1, idCita);
        ResultSet rsEx = psExist.executeQuery();
        if (rsEx.next()) {
            idResenaExistente = rsEx.getInt("idResena");
            califActual = rsEx.getInt("calificacion");
            temaActual = rsEx.getString("tema");
            comentarioActual = rsEx.getString("comentario");
        }

        if ("POST".equalsIgnoreCase(request.getMethod())) {
            String califStr = request.getParameter("calificacion");
            String tema = request.getParameter("tema");
            String comentario = request.getParameter("comentario") != null ? request.getParameter("comentario").trim() : "";

            int calif = 0;
            try { calif = Integer.parseInt(califStr); } catch (Exception ignored) {}

            if (calif < 1 || calif > 5) {
                mensajeError = "Selecciona una calificación válida entre 1 y 5 estrellas.";
            } else if (comentario.length() < 10) {
                mensajeError = "Por favor escribe un comentario de al menos 10 caracteres.";
            } else if (!"MEDICO".equals(tema) && !"ATENCION".equals(tema) && !"HOSPITAL".equals(tema)) {
                mensajeError = "Selecciona un enfoque válido para tu reseña.";
            } else {
                int idResenaProcesar = idResenaExistente;
                if (idResenaExistente == 0) {
                    PreparedStatement psIns = bd.preparar(
                        "INSERT INTO Resena (idCita, idPaciente, idMedico, idHospital, calificacion, comentario, tema, categoria, sentimiento, procesadaIA) " +
                        "VALUES (?, ?, ?, ?, ?, ?, ?, 'Sin clasificar', 'Sin clasificar', FALSE)"
                    );
                    psIns.setInt(1, idCita);
                    psIns.setInt(2, idPaciente);
                    psIns.setInt(3, idMedico);
                    psIns.setInt(4, idHospital);
                    psIns.setInt(5, calif);
                    psIns.setString(6, comentario);
                    psIns.setString(7, tema);
                    psIns.executeUpdate();

                    ResultSet rsKey = psIns.getGeneratedKeys();
                    if (rsKey.next()) idResenaProcesar = rsKey.getInt(1);
                    mensajeExito = "¡Gracias! Tu reseña verificada fue publicada y enviada a análisis inteligente.";
                } else {
                    PreparedStatement psUpd = bd.preparar(
                        "UPDATE Resena SET calificacion = ?, comentario = ?, tema = ?, fecha = CURRENT_TIMESTAMP, procesadaIA = FALSE WHERE idResena = ?"
                    );
                    psUpd.setInt(1, calif);
                    psUpd.setString(2, comentario);
                    psUpd.setString(3, tema);
                    psUpd.setInt(4, idResenaExistente);
                    psUpd.executeUpdate();
                    mensajeExito = "Tu reseña fue actualizada correctamente.";
                }

                califActual = calif;
                temaActual = tema;
                comentarioActual = comentario;
                idResenaExistente = idResenaProcesar;

                // Disparar clasificación y resumen IA en segundo plano (sin bloquear interfaz)
                if (idResenaProcesar > 0) {
                    GeminiService.encolarProcesamientoResena(idResenaProcesar, idMedico, idHospital);
                }
            }
        }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title><%= idResenaExistente > 0 ? "Editar Reseña" : "Escribir Reseña" %> - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .resena-card { max-width: 600px; margin: 25px auto; }
            .form-group { margin-bottom: 16px; }
            .form-group label { display: block; font-weight: bold; color: var(--primary-color); margin-bottom: 6px; }
            .form-control { width: 100%; padding: 10px; border: 1px solid #ccc; border-radius: 6px; box-sizing: border-box; font-size: 0.95rem; font-family: inherit; }
            .btn-submit { background: var(--primary-color); color: white; border: none; padding: 12px 20px; border-radius: 6px; font-weight: bold; font-size: 1rem; cursor: pointer; width: 100%; }
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
            .alerta-exito { background: #d4edda; color: #155724; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #28a745; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="card-panel resena-card">
                <h2 class="section-title" style="font-size: 1.7rem; margin-bottom: 10px;">
                    <%= idResenaExistente > 0 ? "Modificar Reseña Verificada" : "Publicar Reseña Verificada" %>
                </h2>
                <div style="background:#f0f7ff; padding:12px; border-radius:6px; margin-bottom:18px; font-size:0.92rem;">
                    <strong>Folio:</strong> <%= folio %> | <strong>Fecha:</strong> <%= fechaCita %><br>
                    <strong>Especialista:</strong> <%= nombreMed %><br>
                    <strong>Hospital:</strong> <%= nombreHos %>
                </div>

                <% if (mensajeError != null) { %><div class="alerta-error"><%= mensajeError %></div><% } %>
                <% if (mensajeExito != null) { %>
                    <div class="alerta-exito">
                        <%= mensajeExito %><br><br>
                        <a href="resenas.jsp?tipo=medico&id=<%= idMedico %>" class="btn-tel" style="display:inline-block;">Ver perfil y reseñas del médico</a>
                    </div>
                <% } %>

                <form method="POST" action="publicar_resena.jsp?idCita=<%= idCita %>">
                    <div class="form-group">
                        <label for="calificacion">Calificación general (1 a 5 estrellas):</label>
                        <select name="calificacion" id="calificacion" class="form-control" required>
                            <option value="5" <%= califActual == 5 ? "selected" : "" %>>★★★★★ (5 - Excelente)</option>
                            <option value="4" <%= califActual == 4 ? "selected" : "" %>>★★★★☆ (4 - Muy buena)</option>
                            <option value="3" <%= califActual == 3 ? "selected" : "" %>>★★★☆☆ (3 - Regular)</option>
                            <option value="2" <%= califActual == 2 ? "selected" : "" %>>★★☆☆☆ (2 - Deficiente)</option>
                            <option value="1" <%= califActual == 1 ? "selected" : "" %>>★☆☆☆☆ (1 - Mala)</option>
                        </select>
                    </div>

                    <div class="form-group">
                        <label for="tema">Aspecto principal evaluado:</label>
                        <select name="tema" id="tema" class="form-control" required>
                            <option value="MEDICO" <%= "MEDICO".equals(temaActual) ? "selected" : "" %>>Desempeño y trato del médico</option>
                            <option value="ATENCION" <%= "ATENCION".equals(temaActual) ? "selected" : "" %>>Atención recibida y tiempos</option>
                            <option value="HOSPITAL" <%= "HOSPITAL".equals(temaActual) ? "selected" : "" %>>Estado e instalaciones del hospital</option>
                        </select>
                    </div>

                    <div class="form-group">
                        <label for="comentario">Tu experiencia (no incluyas datos personales como teléfono o CURP):</label>
                        <textarea name="comentario" id="comentario" rows="4" class="form-control" required minlength="10" placeholder="Describe la puntualidad, claridad del especialista y limpieza del hospital..."><%= comentarioActual %></textarea>
                    </div>

                    <button type="submit" class="btn-submit"><%= idResenaExistente > 0 ? "Actualizar Reseña" : "Publicar Reseña" %></button>
                </form>
                <p style="text-align:center; margin-top:14px;"><a href="mis_citas.jsp">Volver a Mis Citas</a></p>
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