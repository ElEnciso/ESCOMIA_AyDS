<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, java.net.URLEncoder, conexion.Base"%>
<%
    Base bd = new Base();
    try {
        bd.conectar();
        String idSelStr = request.getParameter("idHospital");
        int idSel = idSelStr != null ? Integer.parseInt(idSelStr) : 0;
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Hospitales - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .hosp-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 25px; align-items: start; }
            @media (max-width: 900px) { .hosp-grid { grid-template-columns: 1fr; } }
            .hosp-item { border: 1px solid #e2e8f0; border-left: 5px solid var(--primary-color); padding: 16px; border-radius: 8px; margin-bottom: 14px; background: #fff; transition: 0.2s; }
            .hosp-item.activo { background: #f0f7ff; border-color: var(--primary-color); }
            .hosp-item h3 { margin: 0 0 8px 0; color: var(--primary-color); }
            .hosp-item p { margin: 4px 0; font-size: 0.95rem; }
            .hosp-actions { display: flex; gap: 10px; margin-top: 12px; flex-wrap: wrap; }
            .btn-mini { padding: 7px 14px; border-radius: 5px; text-decoration: none; font-size: 0.85rem; font-weight: bold; }
            .btn-mapa { background: var(--primary-color); color: white; }
            .btn-medicos { background: #e2e8f0; color: var(--primary-color); }
            .btn-resenas { background: #0ea5e9; color: white; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="tittle">
                <h1 class="section-title" style="font-size: 2rem;">Directorio de Hospitales</h1>
            </div>

            <div class="hosp-grid">
                <div>
                    <%
                        ResultSet rs = bd.consulta(
                            "SELECT h.*, ROUND(AVG(r.calificacion), 1) AS promedio, COUNT(r.idResena) AS totalRes " +
                            "FROM Hospital h LEFT JOIN Resena r ON h.idHospital = r.idHospital " +
                            "GROUP BY h.idHospital ORDER BY h.NombreHos"
                        );
                        String nombreMapa = null, dirMapa = null, munMapa = null, resumenIAMapa = null;
                        double promMapa = 0;
                        int totalResMapa = 0;

                        while (rs.next()) {
                            int idH = rs.getInt("idHospital");
                            if (idSel == 0) idSel = idH;
                            boolean esSel = (idH == idSel);
                            if (esSel) {
                                nombreMapa = rs.getString("NombreHos");
                                dirMapa = rs.getString("DireccionHos");
                                munMapa = rs.getString("MunicipioDelegacion");
                                resumenIAMapa = rs.getString("resumenIA");
                                promMapa = rs.getDouble("promedio");
                                totalResMapa = rs.getInt("totalRes");
                            }
                    %>
                    <div class="hosp-item <%= esSel ? "activo" : "" %>">
                        <h3><%= rs.getString("NombreHos") %></h3>
                        <p><strong>Dirección:</strong> <%= rs.getString("DireccionHos") %></p>
                        <p><strong>Alcaldía / Municipio:</strong> <%= rs.getString("MunicipioDelegacion") %></p>
                        <p><strong>Teléfono:</strong> <%= rs.getString("TelefonoHos") %></p>
                        <p><strong>Calificación:</strong> <%= rs.getInt("totalRes") > 0 ? rs.getDouble("promedio") + " / 5.0 (" + rs.getInt("totalRes") + " reseñas)" : "Sin calificación aún" %></p>
                        <div class="hosp-actions">
                            <a href="hospitales.jsp?idHospital=<%= idH %>" class="btn-mini btn-mapa">Ver en Mapa</a>
                            <a href="medicos.jsp?idHospital=<%= idH %>" class="btn-mini btn-medicos">Ver Médicos</a>
                            <a href="resenas.jsp?tipo=hospital&id=<%= idH %>" class="btn-mini btn-resenas">Reseñas</a>
                        </div>
                    </div>
                    <% } %>
                </div>

                <div class="card-panel" style="position: sticky; top: 90px;">
                    <% if (nombreMapa != null) {
                        String queryMaps = URLEncoder.encode(nombreMapa + ", " + dirMapa + ", " + munMapa, "UTF-8");
                    %>
                        <h3 style="margin-top:0; color:var(--primary-color);"><%= nombreMapa %></h3>
                        <p style="font-size:0.95rem; color:var(--text-light);"><%= dirMapa %>, <%= munMapa %></p>
                        <div style="width:100%; height:350px; border-radius:8px; overflow:hidden; margin: 15px 0;">
                            <iframe src="https://maps.google.com/maps?q=<%= queryMaps %>&t=&z=16&ie=UTF8&iwloc=&output=embed" width="100%" height="100%" style="border:0;" allowfullscreen="" loading="lazy"></iframe>
                        </div>
                        <% if (resumenIAMapa != null && !resumenIAMapa.isEmpty()) { %>
                            <div style="background:#f0f9ff; border-left:4px solid #0284c7; padding:12px; border-radius:6px; font-size:0.9rem;">
                                <strong>Resumen IA de pacientes:</strong> <%= resumenIAMapa %>
                            </div>
                        <% } %>
                    <% } else { %>
                        <p>No hay hospitales registrados aún.</p>
                    <% } %>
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