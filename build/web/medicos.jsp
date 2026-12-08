<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base"%>
<%
    String idEspFiltro = request.getParameter("idEspecialidad") != null ? request.getParameter("idEspecialidad") : "";
    String idHosFiltro = request.getParameter("idHospital") != null ? request.getParameter("idHospital") : "";

    Base bd = new Base();
    try {
        bd.conectar();
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Directorio de Médicos - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .filtros-box { display: flex; gap: 15px; flex-wrap: wrap; align-items: flex-end; margin-bottom: 25px; }
            .filtro-item { flex: 1; min-width: 220px; }
            .filtro-item label { display: block; font-weight: bold; color: var(--primary-color); margin-bottom: 5px; }
            .form-control { width: 100%; padding: 10px; border: 1px solid #ccc; border-radius: 6px; box-sizing: border-box; font-size: 0.95rem; }
            .btn-buscar { background: var(--primary-color); color: white; border: none; padding: 11px 22px; border-radius: 6px; font-weight: bold; cursor: pointer; }
            .medicos-grid { display: grid; grid-template-columns: repeat(auto-fill, minmax(320px, 1fr)); gap: 20px; }
            .medico-card { background: white; border-radius: 8px; padding: 20px; box-shadow: 0 4px 6px rgba(0,0,0,0.06); border-top: 4px solid var(--primary-color); display: flex; flex-direction: column; justify-content: space-between; }
            .medico-card h3 { margin: 0 0 6px 0; color: var(--primary-color); font-size: 1.25rem; }
            .esp-tag { display: inline-block; background: #e0f2fe; color: #0369a1; padding: 4px 10px; border-radius: 12px; font-size: 0.85rem; font-weight: bold; margin-bottom: 10px; }
            .medico-meta { font-size: 0.92rem; color: var(--text-light); margin: 4px 0; }
            .card-actions { display: flex; gap: 10px; margin-top: 16px; }
            .btn-agenda { flex: 1; text-align: center; background: var(--primary-color); color: white; padding: 9px; border-radius: 6px; text-decoration: none; font-weight: bold; font-size: 0.9rem; }
            .btn-resena { flex: 1; text-align: center; background: #e2e8f0; color: var(--primary-color); padding: 9px; border-radius: 6px; text-decoration: none; font-weight: bold; font-size: 0.9rem; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <h1 class="section-title" style="font-size: 2rem;">Directorio de Especialistas</h1>
            </div>

            <div class="card-panel">
                <form method="GET" action="medicos.jsp" class="filtros-box">
                    <div class="filtro-item">
                        <label for="idEspecialidad">Especialidad:</label>
                        <select name="idEspecialidad" id="idEspecialidad" class="form-control">
                            <option value="">Todas las especialidades</option>
                            <%
                                ResultSet rsEsp = bd.consulta("SELECT * FROM Especialidad ORDER BY NombreEspecialidad");
                                while (rsEsp.next()) {
                                    String val = String.valueOf(rsEsp.getInt("idEspecialidad"));
                            %>
                                <option value="<%= val %>" <%= val.equals(idEspFiltro) ? "selected" : "" %>><%= rsEsp.getString("NombreEspecialidad") %></option>
                            <% } %>
                        </select>
                    </div>

                    <div class="filtro-item">
                        <label for="idHospital">Hospital:</label>
                        <select name="idHospital" id="idHospital" class="form-control">
                            <option value="">Todos los hospitales</option>
                            <%
                                ResultSet rsHos = bd.consulta("SELECT * FROM Hospital ORDER BY NombreHos");
                                while (rsHos.next()) {
                                    String val = String.valueOf(rsHos.getInt("idHospital"));
                            %>
                                <option value="<%= val %>" <%= val.equals(idHosFiltro) ? "selected" : "" %>><%= rsHos.getString("NombreHos") %></option>
                            <% } %>
                        </select>
                    </div>

                    <button type="submit" class="btn-buscar">Filtrar Médicos</button>
                    <% if (!idEspFiltro.isEmpty() || !idHosFiltro.isEmpty()) { %>
                        <a href="medicos.jsp" style="padding: 10px 15px; background: #e2e8f0; border-radius: 6px; text-decoration: none; color: #333;">Limpiar</a>
                    <% } %>
                </form>
            </div>

            <div class="medicos-grid">
                <%
                    StringBuilder sql = new StringBuilder(
                        "SELECT m.idMedico, m.NombreMed, m.ApellidoMed, m.Cedula, e.NombreEspecialidad, " +
                        "ROUND(AVG(r.calificacion), 1) AS promedio, COUNT(DISTINCT r.idResena) AS totalRes, " +
                        "GROUP_CONCAT(DISTINCT h.NombreHos SEPARATOR ', ') AS hospitales " +
                        "FROM Medico m " +
                        "JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad " +
                        "LEFT JOIN Resena r ON m.idMedico = r.idMedico " +
                        "LEFT JOIN Disponibilidad d ON m.idMedico = d.idMedico " +
                        "LEFT JOIN Hospital h ON d.idHospital = h.idHospital " +
                        "WHERE 1=1 "
                    );

                    if (!idEspFiltro.isEmpty()) sql.append("AND m.idEspecialidad = ? ");
                    if (!idHosFiltro.isEmpty()) sql.append("AND d.idHospital = ? ");
                    sql.append("GROUP BY m.idMedico ORDER BY m.ApellidoMed ASC");

                    PreparedStatement ps = bd.preparar(sql.toString());
                    int idx = 1;
                    if (!idEspFiltro.isEmpty()) ps.setInt(idx++, Integer.parseInt(idEspFiltro));
                    if (!idHosFiltro.isEmpty()) ps.setInt(idx++, Integer.parseInt(idHosFiltro));

                    ResultSet rsM = ps.executeQuery();
                    boolean hayMedicos = false;
                    while (rsM.next()) {
                        hayMedicos = true;
                        int idM = rsM.getInt("idMedico");
                        int totalRes = rsM.getInt("totalRes");
                        String hosps = rsM.getString("hospitales");
                %>
                <div class="medico-card">
                    <div>
                        <span class="esp-tag"><%= rsM.getString("NombreEspecialidad") %></span>
                        <h3>Dr(a). <%= rsM.getString("NombreMed") %> <%= rsM.getString("ApellidoMed") %></h3>
                        <p class="medico-meta"><strong>Cédula Prof.:</strong> <%= rsM.getString("Cedula") %></p>
                        <p class="medico-meta"><strong>Hospitales:</strong> <%= (hosps != null && !hosps.isEmpty()) ? hosps : "Por asignar en agenda" %></p>
                        <p class="medico-meta"><strong>Calificación:</strong> <%= totalRes > 0 ? "★ " + rsM.getDouble("promedio") + " / 5.0 (" + totalRes + " reseñas)" : "Sin reseñas aún" %></p>
                    </div>
                    <div class="card-actions">
                        <a href="agenda_medico.jsp?idMedico=<%= idM %>" class="btn-agenda">Ver Agenda</a>
                        <a href="resenas.jsp?tipo=medico&id=<%= idM %>" class="btn-resena">Reseñas</a>
                    </div>
                </div>
                <% }
                   if (!hayMedicos) { %>
                    <div class="card-panel" style="grid-column: 1 / -1; text-align: center;">
                        <p>No se encontraron médicos que coincidan con los filtros seleccionados.</p>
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