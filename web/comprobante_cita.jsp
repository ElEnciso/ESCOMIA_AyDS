<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base, conexion.SeguridadUtil"%>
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

    Base bd = new Base();
    try {
        bd.conectar();
        PreparedStatement ps = bd.preparar(
            "SELECT c.Folio, c.estado, c.fechaCreacion, d.Fecha, d.Hora, " +
            "m.NombreMed, m.ApellidoMed, m.Cedula, e.NombreEspecialidad, " +
            "h.NombreHos, h.DireccionHos, h.TelefonoHos, h.MunicipioDelegacion, " +
            "p.NombrePac, p.ApellidoPac, p.CURP " +
            "FROM Cita c " +
            "JOIN Disponibilidad d ON c.idDisponibilidad = d.idDisponibilidad " +
            "JOIN Medico m ON d.idMedico = m.idMedico " +
            "JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad " +
            "JOIN Hospital h ON d.idHospital = h.idHospital " +
            "JOIN Paciente p ON c.idPaciente = p.idPaciente " +
            "WHERE c.idCita = ? AND c.idPaciente = ?"
        );
        ps.setInt(1, idCita);
        ps.setInt(2, idPaciente);
        ResultSet rs = ps.executeQuery();
        if (!rs.next()) {
            response.sendRedirect("mis_citas.jsp");
            return;
        }
        String curpOfuscado = SeguridadUtil.ofuscarTexto(SeguridadUtil.descifrar(rs.getString("CURP")));
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Comprobante <%= rs.getString("Folio") %> - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .ticket-card { max-width: 650px; margin: 25px auto; border-top: 6px solid var(--primary-color); }
            .folio-banner { background: #f0f7ff; border: 1px dashed var(--primary-color); padding: 15px; border-radius: 8px; text-align: center; margin-bottom: 20px; }
            .folio-code { font-size: 1.8rem; font-weight: bold; color: var(--primary-color); letter-spacing: 2px; }
            .detalle-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 14px; margin-bottom: 20px; }
            @media (max-width: 600px) { .detalle-grid { grid-template-columns: 1fr; } }
            .dato-box { background: #f8fafc; padding: 12px; border-radius: 6px; }
            .dato-label { font-size: 0.8rem; color: var(--text-light); text-transform: uppercase; font-weight: bold; }
            .dato-val { font-size: 1.05rem; font-weight: 600; color: var(--text-dark); margin-top: 3px; }
            @media print {
                header, .no-print, footer { display: none !important; }
                .ticket-card { box-shadow: none; border: 1px solid #000; }
            }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="card-panel ticket-card">
                <% if ("1".equals(request.getParameter("nueva"))) { %>
                    <div style="background:#d4edda; color:#155724; padding:12px; border-radius:6px; margin-bottom:15px; text-align:center; font-weight:bold;" class="no-print">
                        ¡Cita confirmada exitosamente! Conserva tu folio de atención.
                    </div>
                <% } %>

                <h2 style="text-align:center; color:var(--primary-color); margin-top:0;">Comprobante Oficial de Cita Médica</h2>

                <div class="folio-banner">
                    <div style="font-size:0.85rem; color:var(--text-light);">FOLIO ÚNICO DE CITA</div>
                    <div class="folio-code"><%= rs.getString("Folio") %></div>
                    <div style="font-size:0.9rem; margin-top:4px;">Estado: <strong><%= rs.getString("estado") %></strong></div>
                </div>

                <div class="detalle-grid">
                    <div class="dato-box">
                        <div class="dato-label">Paciente</div>
                        <div class="dato-val"><%= rs.getString("NombrePac") %> <%= rs.getString("ApellidoPac") %></div>
                        <div style="font-size:0.85rem; color:#64748b;">CURP: <%= curpOfuscado %></div>
                    </div>
                    <div class="dato-box">
                        <div class="dato-label">Fecha y Hora de Consulta</div>
                        <div class="dato-val"><%= rs.getDate("Fecha") %> — <%= rs.getTime("Hora").toString().substring(0,5) %> hrs</div>
                    </div>
                    <div class="dato-box">
                        <div class="dato-label">Especialista</div>
                        <div class="dato-val">Dr(a). <%= rs.getString("NombreMed") %> <%= rs.getString("ApellidoMed") %></div>
                        <div style="font-size:0.85rem; color:#64748b;"><%= rs.getString("NombreEspecialidad") %> (Céd. <%= rs.getString("Cedula") %>)</div>
                    </div>
                    <div class="dato-box">
                        <div class="dato-label">Hospital / Sede</div>
                        <div class="dato-val"><%= rs.getString("NombreHos") %></div>
                        <div style="font-size:0.85rem; color:#64748b;"><%= rs.getString("DireccionHos") %>, <%= rs.getString("MunicipioDelegacion") %></div>
                    </div>
                </div>

                <div style="display:flex; gap:12px; justify-content:center;" class="no-print">
                    <button onclick="window.print()" class="btn-tel" style="border:none; cursor:pointer;">Imprimir / Guardar PDF</button>
                    <a href="mis_citas.jsp" style="padding:10px 20px; background:#e2e8f0; color:#333; border-radius:5px; text-decoration:none; font-weight:bold;">Ir a Mis Citas</a>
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