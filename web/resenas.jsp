<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base"%>
<%
    String tipo = request.getParameter("tipo");
    String idStr = request.getParameter("id");
    if (tipo == null || idStr == null || (!"medico".equals(tipo) && !"hospital".equals(tipo))) {
        response.sendRedirect("medicos.jsp");
        return;
    }
    int idEntidad = Integer.parseInt(idStr);
    String catFiltro = request.getParameter("categoria") != null ? request.getParameter("categoria").trim() : "";
    String sentFiltro = request.getParameter("sentimiento") != null ? request.getParameter("sentimiento").trim() : "";

    Base bd = new Base();
    try {
        bd.conectar();

        String tituloEntidad = "";
        String subtituloEntidad = "";
        String resumenIA = null;
        double promedio = 0;
        int totalResenas = 0;

        if ("medico".equals(tipo)) {
            PreparedStatement psM = bd.preparar(
                "SELECT m.NombreMed, m.ApellidoMed, m.Cedula, m.resumenIA, e.NombreEspecialidad, " +
                "ROUND(AVG(r.calificacion), 1) AS prom, COUNT(r.idResena) AS tot " +
                "FROM Medico m JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad " +
                "LEFT JOIN Resena r ON m.idMedico = r.idMedico " +
                "WHERE m.idMedico = ? GROUP BY m.idMedico"
            );
            psM.setInt(1, idEntidad);
            ResultSet rsM = psM.executeQuery();
            if (!rsM.next()) {
                response.sendRedirect("medicos.jsp");
                return;
            }
            tituloEntidad = "Dr(a). " + rsM.getString("NombreMed") + " " + rsM.getString("ApellidoMed");
            subtituloEntidad = rsM.getString("NombreEspecialidad") + " — Cédula: " + rsM.getString("Cedula");
            resumenIA = rsM.getString("resumenIA");
            promedio = rsM.getDouble("prom");
            totalResenas = rsM.getInt("tot");
        } else {
            PreparedStatement psH = bd.preparar(
                "SELECT h.NombreHos, h.DireccionHos, h.MunicipioDelegacion, h.resumenIA, " +
                "ROUND(AVG(r.calificacion), 1) AS prom, COUNT(r.idResena) AS tot " +
                "FROM Hospital h LEFT JOIN Resena r ON h.idHospital = r.idHospital " +
                "WHERE h.idHospital = ? GROUP BY h.idHospital"
            );
            psH.setInt(1, idEntidad);
            ResultSet rsH = psH.executeQuery();
            if (!rsH.next()) {
                response.sendRedirect("hospitales.jsp");
                return;
            }
            tituloEntidad = rsH.getString("NombreHos");
            subtituloEntidad = rsH.getString("DireccionHos") + ", " + rsH.getString("MunicipioDelegacion");
            resumenIA = rsH.getString("resumenIA");
            promedio = rsH.getDouble("prom");
            totalResenas = rsH.getInt("tot");
        }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Reseñas - <%= tituloEntidad %></title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .resumen-ia-box { background: linear-gradient(135deg, #f0f9ff 0%, #e0f2fe 100%); border: 1px solid #bae6fd; border-left: 5px solid #0284c7; padding: 18px; border-radius: 8px; margin-bottom: 24px; }
            .resumen-ia-box h3 { margin: 0 0 8px 0; color: #0369a1; font-size: 1.1rem; }
            .filtros-res { display: flex; gap: 12px; flex-wrap: wrap; align-items: flex-end; margin-bottom: 20px; }
            .resena-item { border: 1px solid #e2e8f0; border-radius: 8px; padding: 16px; margin-bottom: 14px; background: white; }
            .resena-header { display: flex; justify-content: space-between; align-items: center; flex-wrap: wrap; gap: 8px; margin-bottom: 8px; }
            .tag { padding: 3px 10px; border-radius: 12px; font-size: 0.78rem; font-weight: bold; }
            .tag-cat { background: #f1f5f9; color: #334155; }
            .sent-pos { background: #dcfce7; color: #166534; }
            .sent-neu { background: #fef9c3; color: #854d0e; }
            .sent-neg { background: #fee2e2; color: #991b1b; }
            .sent-pend { background: #e2e8f0; color: #475569; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <div>
                    <h1 class="section-title" style="font-size: 1.9rem;"><%= tituloEntidad %></h1>
                    <p style="margin:4px 0 0 0; color:var(--text-light);"><%= subtituloEntidad %></p>
                </div>
                <% if ("medico".equals(tipo)) { %>
                    <a href="agenda_medico.jsp?idMedico=<%= idEntidad %>" class="btn-tel">Ver Agenda</a>
                <% } else { %>
                    <a href="hospitales.jsp?idHospital=<%= idEntidad %>" class="btn-tel">Ver en Mapa</a>
                <% } %>
            </div>

            <div class="card-panel">
                <div style="display:flex; align-items:center; gap:20px; margin-bottom:18px; flex-wrap:wrap;">
                    <div style="font-size:2.2rem; font-weight:bold; color:var(--primary-color);">
                        <%= totalResenas > 0 ? "★ " + promedio + " / 5.0" : "Sin calificación" %>
                    </div>
                    <div style="color:var(--text-light);">
                        Basado en <strong><%= totalResenas %></strong> reseña(s) verificada(s) de pacientes que asistieron a consulta.
                    </div>
                </div>

                <%-- Resumen ejecutivo generado por IA (Ext 3: si no existe, no bloquea) --%>
                <% if (resumenIA != null && !resumenIA.trim().isEmpty()) { %>
                    <div class="resumen-ia-box">
                        <h3>Resumen Ejecutivo Generado por IA (Gemini)</h3>
                        <p style="margin:0; color:#0f172a;"><%= resumenIA %></p>
                    </div>
                <% } %>

                <%-- Filtros por Categoría y Sentimiento --%>
                <form method="GET" action="resenas.jsp" class="filtros-res">
                    <input type="hidden" name="tipo" value="<%= tipo %>">
                    <input type="hidden" name="id" value="<%= idEntidad %>">

                    <div>
                        <label style="display:block; font-weight:bold; color:var(--primary-color); margin-bottom:4px;">Categoría IA:</label>
                        <select name="categoria" style="padding:8px 12px; border:1px solid #ccc; border-radius:6px;">
                            <option value="">Todas las categorías</option>
                            <option value="Trato del médico" <%= "Trato del médico".equals(catFiltro) ? "selected" : "" %>>Trato del médico</option>
                            <option value="Tiempo de espera" <%= "Tiempo de espera".equals(catFiltro) ? "selected" : "" %>>Tiempo de espera</option>
                            <option value="Instalaciones" <%= "Instalaciones".equals(catFiltro) ? "selected" : "" %>>Instalaciones</option>
                            <option value="Limpieza" <%= "Limpieza".equals(catFiltro) ? "selected" : "" %>>Limpieza</option>
                            <option value="Costo" <%= "Costo".equals(catFiltro) ? "selected" : "" %>>Costo</option>
                        </select>
                    </div>

                    <div>
                        <label style="display:block; font-weight:bold; color:var(--primary-color); margin-bottom:4px;">Sentimiento IA:</label>
                        <select name="sentimiento" style="padding:8px 12px; border:1px solid #ccc; border-radius:6px;">
                            <option value="">Todos los sentimientos</option>
                            <option value="Positivo" <%= "Positivo".equals(sentFiltro) ? "selected" : "" %>>Positivo</option>
                            <option value="Neutro" <%= "Neutro".equals(sentFiltro) ? "selected" : "" %>>Neutro</option>
                            <option value="Negativo" <%= "Negativo".equals(sentFiltro) ? "selected" : "" %>>Negativo</option>
                        </select>
                    </div>

                    <button type="submit" class="btn-tel" style="border:none; cursor:pointer;">Filtrar Reseñas</button>
                    <% if (!catFiltro.isEmpty() || !sentFiltro.isEmpty()) { %>
                        <a href="resenas.jsp?tipo=<%= tipo %>&id=<%= idEntidad %>" style="padding:9px 14px; background:#e2e8f0; border-radius:6px; text-decoration:none; color:#333;">Limpiar</a>
                    <% } %>
                </form>

                <%
                    String campoWhere = "medico".equals(tipo) ? "r.idMedico = ?" : "r.idHospital = ?";
                    StringBuilder sqlR = new StringBuilder(
                        "SELECT r.calificacion, r.comentario, r.fecha, r.tema, r.categoria, r.sentimiento, " +
                        "LEFT(p.NombrePac, 1) AS iniNom, LEFT(p.ApellidoPac, 1) AS iniApe " +
                        "FROM Resena r JOIN Paciente p ON r.idPaciente = p.idPaciente " +
                        "WHERE " + campoWhere + " "
                    );
                    if (!catFiltro.isEmpty()) sqlR.append("AND r.categoria = ? ");
                    if (!sentFiltro.isEmpty()) sqlR.append("AND r.sentimiento = ? ");
                    sqlR.append("ORDER BY r.fecha DESC");

                    PreparedStatement psR = bd.preparar(sqlR.toString());
                    int idx = 1;
                    psR.setInt(idx++, idEntidad);
                    if (!catFiltro.isEmpty()) psR.setString(idx++, catFiltro);
                    if (!sentFiltro.isEmpty()) psR.setString(idx++, sentFiltro);

                    ResultSet rsR = psR.executeQuery();
                    boolean hayComentarios = false;
                    while (rsR.next()) {
                        hayComentarios = true;
                        int est = rsR.getInt("calificacion");
                        String sent = rsR.getString("sentimiento");
                        String sentCss = "Positivo".equalsIgnoreCase(sent) ? "sent-pos"
                                       : ("Negativo".equalsIgnoreCase(sent) ? "sent-neg"
                                       : ("Neutro".equalsIgnoreCase(sent) ? "sent-neu" : "sent-pend"));
                %>
                <div class="resena-item">
                    <div class="resena-header">
                        <div>
                            <strong>Paciente Verificado (<%= rsR.getString("iniNom") %>.<%= rsR.getString("iniApe") %>.)</strong>
                            <span style="color:#f59e0b; font-weight:bold; margin-left:8px;">
                                <%= "★".repeat(est) + "☆".repeat(5 - est) %>
                            </span>
                        </div>
                        <div style="display:flex; gap:6px; align-items:center;">
                            <span class="tag tag-cat"><%= rsR.getString("categoria") %></span>
                            <span class="tag <%= sentCss %>"><%= sent %></span>
                            <span style="font-size:0.82rem; color:#94a3b8;"><%= rsR.getTimestamp("fecha").toString().substring(0, 10) %></span>
                        </div>
                    </div>
                    <p style="margin:6px 0 0 0; color:var(--text-dark);"><%= rsR.getString("comentario") %></p>
                </div>
                <% }
                   if (!hayComentarios) { %>
                    <p style="text-align:center; color:var(--text-light); padding:20px;">No hay reseñas registradas que coincidan con los criterios actuales.</p>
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