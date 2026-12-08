<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base, conexion.SeguridadUtil"%>
<%
    // Ext 1: Verificar sesión y rol ADMINISTRADOR
    String rolActual = (String) session.getAttribute("rol");
    if (rolActual == null || !"ADMINISTRADOR".equals(rolActual)) {
        response.sendRedirect("login.jsp");
        return;
    }

    String tab = request.getParameter("tab");
    if (tab == null || (!tab.equals("hospitales") && !tab.equals("especialidades") && !tab.equals("medicos"))) {
        tab = "hospitales";
    }

    String mensajeExito = null;
    String mensajeError = null;

    Base bd = new Base();
    try {
        bd.conectar();

        if ("POST".equalsIgnoreCase(request.getMethod())) {
            String accion = request.getParameter("accion");

            // ==========================================
            // 1. ACCIONES DE HOSPITALES
            // ==========================================
            if ("guardar_hospital".equals(accion)) {
                tab = "hospitales";
                String idStr = request.getParameter("idHospital");
                String nombre = request.getParameter("nombreHos") != null ? request.getParameter("nombreHos").trim() : "";
                String direccion = request.getParameter("direccionHos") != null ? request.getParameter("direccionHos").trim() : "";
                String telefono = request.getParameter("telefonoHos") != null ? request.getParameter("telefonoHos").trim() : "";
                String municipio = request.getParameter("municipioDelegacion") != null ? request.getParameter("municipioDelegacion").trim() : "";

                if (nombre.isEmpty() || direccion.isEmpty() || telefono.isEmpty() || municipio.isEmpty()) {
                    mensajeError = "Todos los campos del hospital son obligatorios.";
                } else if (idStr == null || idStr.isEmpty()) {
                    PreparedStatement psDup = bd.preparar("SELECT idHospital FROM Hospital WHERE NombreHos = ?");
                    psDup.setString(1, nombre);
                    if (psDup.executeQuery().next()) {
                        mensajeError = "Ya existe un hospital registrado con ese nombre.";
                    } else {
                        PreparedStatement psIns = bd.preparar("INSERT INTO Hospital (NombreHos, DireccionHos, TelefonoHos, MunicipioDelegacion) VALUES (?, ?, ?, ?)");
                        psIns.setString(1, nombre);
                        psIns.setString(2, direccion);
                        psIns.setString(3, telefono);
                        psIns.setString(4, municipio);
                        psIns.executeUpdate();
                        mensajeExito = "Hospital registrado correctamente.";
                    }
                } else {
                    int idHospital = Integer.parseInt(idStr);
                    PreparedStatement psUpd = bd.preparar("UPDATE Hospital SET NombreHos = ?, DireccionHos = ?, TelefonoHos = ?, MunicipioDelegacion = ? WHERE idHospital = ?");
                    psUpd.setString(1, nombre);
                    psUpd.setString(2, direccion);
                    psUpd.setString(3, telefono);
                    psUpd.setString(4, municipio);
                    psUpd.setInt(5, idHospital);
                    psUpd.executeUpdate();
                    mensajeExito = "Datos del hospital actualizados.";
                }
            } else if ("eliminar_hospital".equals(accion)) {
                tab = "hospitales";
                int idHospital = Integer.parseInt(request.getParameter("idHospital"));
                // Ext 3: Verificar dependencias en Disponibilidad
                PreparedStatement psDep = bd.preparar("SELECT COUNT(*) FROM Disponibilidad WHERE idHospital = ?");
                psDep.setInt(1, idHospital);
                ResultSet rsDep = psDep.executeQuery();
                rsDep.next();
                if (rsDep.getInt(1) > 0) {
                    mensajeError = "No se puede eliminar el hospital porque tiene horarios o citas vinculadas.";
                } else {
                    PreparedStatement psDel = bd.preparar("DELETE FROM Hospital WHERE idHospital = ?");
                    psDel.setInt(1, idHospital);
                    psDel.executeUpdate();
                    mensajeExito = "Hospital eliminado correctamente.";
                }
            }

            // ==========================================
            // 2. ACCIONES DE ESPECIALIDADES
            // ==========================================
            else if ("guardar_especialidad".equals(accion)) {
                tab = "especialidades";
                String idStr = request.getParameter("idEspecialidad");
                String nombreEsp = request.getParameter("nombreEspecialidad") != null ? request.getParameter("nombreEspecialidad").trim() : "";

                if (nombreEsp.isEmpty()) {
                    mensajeError = "El nombre de la especialidad es obligatorio.";
                } else if (idStr == null || idStr.isEmpty()) {
                    PreparedStatement psDup = bd.preparar("SELECT idEspecialidad FROM Especialidad WHERE NombreEspecialidad = ?");
                    psDup.setString(1, nombreEsp);
                    if (psDup.executeQuery().next()) {
                        mensajeError = "Esa especialidad ya está registrada.";
                    } else {
                        PreparedStatement psIns = bd.preparar("INSERT INTO Especialidad (NombreEspecialidad) VALUES (?)");
                        psIns.setString(1, nombreEsp);
                        psIns.executeUpdate();
                        mensajeExito = "Especialidad agregada correctamente.";
                    }
                } else {
                    int idEsp = Integer.parseInt(idStr);
                    PreparedStatement psUpd = bd.preparar("UPDATE Especialidad SET NombreEspecialidad = ? WHERE idEspecialidad = ?");
                    psUpd.setString(1, nombreEsp);
                    psUpd.setInt(2, idEsp);
                    psUpd.executeUpdate();
                    mensajeExito = "Especialidad actualizada.";
                }
            } else if ("eliminar_especialidad".equals(accion)) {
                tab = "especialidades";
                int idEsp = Integer.parseInt(request.getParameter("idEspecialidad"));
                // Ext 3: Verificar dependencias en Medico
                PreparedStatement psDep = bd.preparar("SELECT COUNT(*) FROM Medico WHERE idEspecialidad = ?");
                psDep.setInt(1, idEsp);
                ResultSet rsDep = psDep.executeQuery();
                rsDep.next();
                if (rsDep.getInt(1) > 0) {
                    mensajeError = "No se puede eliminar la especialidad porque tiene médicos asignados.";
                } else {
                    PreparedStatement psDel = bd.preparar("DELETE FROM Especialidad WHERE idEspecialidad = ?");
                    psDel.setInt(1, idEsp);
                    psDel.executeUpdate();
                    mensajeExito = "Especialidad eliminada correctamente.";
                }
            }

            // ==========================================
            // 3. ACCIONES DE MÉDICOS
            // ==========================================
            else if ("guardar_medico".equals(accion)) {
                tab = "medicos";
                String idMedStr = request.getParameter("idMedico");
                String nombreMed = request.getParameter("nombreMed") != null ? request.getParameter("nombreMed").trim() : "";
                String apellidoMed = request.getParameter("apellidoMed") != null ? request.getParameter("apellidoMed").trim() : "";
                String cedula = request.getParameter("cedula") != null ? request.getParameter("cedula").trim() : "";
                String idEspStr = request.getParameter("idEspecialidad");
                String correo = request.getParameter("correo") != null ? request.getParameter("correo").trim().toLowerCase() : "";
                String password = request.getParameter("password");

                if (nombreMed.isEmpty() || apellidoMed.isEmpty() || cedula.isEmpty() || idEspStr == null || correo.isEmpty()) {
                    mensajeError = "Todos los campos obligatorios del médico deben completarse.";
                } else if (!SeguridadUtil.validarCorreo(correo)) {
                    mensajeError = "El formato del correo del médico no es válido.";
                } else if (idMedStr == null || idMedStr.isEmpty()) {
                    if (password == null || password.length() < 6) {
                        mensajeError = "La contraseña inicial del médico debe tener al menos 6 caracteres.";
                    } else {
                        PreparedStatement psDupCorreo = bd.preparar("SELECT idUsuario FROM Usuario WHERE correo = ?");
                        psDupCorreo.setString(1, correo);
                        PreparedStatement psDupCed = bd.preparar("SELECT idMedico FROM Medico WHERE Cedula = ?");
                        psDupCed.setString(1, cedula);

                        if (psDupCorreo.executeQuery().next()) {
                            mensajeError = "El correo electrónico ya está en uso por otro usuario.";
                        } else if (psDupCed.executeQuery().next()) {
                            mensajeError = "La cédula profesional ya está registrada.";
                        } else {
                            bd.getConnection().setAutoCommit(false);
                            PreparedStatement psUser = bd.preparar("INSERT INTO Usuario (correo, contrasenaHash, rol, estatus) VALUES (?, ?, 'MEDICO', 'VALIDADO')");
                            psUser.setString(1, correo);
                            psUser.setString(2, SeguridadUtil.hashSHA256(password));
                            psUser.executeUpdate();

                            ResultSet rsKey = psUser.getGeneratedKeys();
                            int idUsuario = 0;
                            if (rsKey.next()) idUsuario = rsKey.getInt(1);

                            PreparedStatement psMed = bd.preparar("INSERT INTO Medico (idUsuario, idEspecialidad, NombreMed, ApellidoMed, Cedula) VALUES (?, ?, ?, ?, ?)");
                            psMed.setInt(1, idUsuario);
                            psMed.setInt(2, Integer.parseInt(idEspStr));
                            psMed.setString(3, nombreMed);
                            psMed.setString(4, apellidoMed);
                            psMed.setString(5, cedula);
                            psMed.executeUpdate();

                            bd.getConnection().commit();
                            bd.getConnection().setAutoCommit(true);
                            mensajeExito = "Médico y cuenta de acceso registrados correctamente.";
                        }
                    }
                } else {
                    int idMedico = Integer.parseInt(idMedStr);
                    int idUsuario = Integer.parseInt(request.getParameter("idUsuario"));

                    bd.getConnection().setAutoCommit(false);
                    PreparedStatement psMed = bd.preparar("UPDATE Medico SET idEspecialidad = ?, NombreMed = ?, ApellidoMed = ?, Cedula = ? WHERE idMedico = ?");
                    psMed.setInt(1, Integer.parseInt(idEspStr));
                    psMed.setString(2, nombreMed);
                    psMed.setString(3, apellidoMed);
                    psMed.setString(4, cedula);
                    psMed.setInt(5, idMedico);
                    psMed.executeUpdate();

                    if (password != null && !password.trim().isEmpty()) {
                        PreparedStatement psUser = bd.preparar("UPDATE Usuario SET correo = ?, contrasenaHash = ? WHERE idUsuario = ?");
                        psUser.setString(1, correo);
                        psUser.setString(2, SeguridadUtil.hashSHA256(password));
                        psUser.setInt(3, idUsuario);
                        psUser.executeUpdate();
                    } else {
                        PreparedStatement psUser = bd.preparar("UPDATE Usuario SET correo = ? WHERE idUsuario = ?");
                        psUser.setString(1, correo);
                        psUser.setInt(2, idUsuario);
                        psUser.executeUpdate();
                    }
                    bd.getConnection().commit();
                    bd.getConnection().setAutoCommit(true);
                    mensajeExito = "Datos del médico actualizados.";
                }
            } else if ("eliminar_medico".equals(accion)) {
                tab = "medicos";
                int idMedico = Integer.parseInt(request.getParameter("idMedico"));
                int idUsuario = Integer.parseInt(request.getParameter("idUsuario"));

                // Ext 3: Verificar dependencias en Disponibilidad / Citas
                PreparedStatement psDep = bd.preparar("SELECT COUNT(*) FROM Disponibilidad WHERE idMedico = ?");
                psDep.setInt(1, idMedico);
                ResultSet rsDep = psDep.executeQuery();
                rsDep.next();
                if (rsDep.getInt(1) > 0) {
                    mensajeError = "No se puede eliminar al médico porque tiene horarios o citas registradas.";
                } else {
                    PreparedStatement psDelUser = bd.preparar("DELETE FROM Usuario WHERE idUsuario = ?");
                    psDelUser.setInt(1, idUsuario);
                    psDelUser.executeUpdate(); // ON DELETE CASCADE elimina también de Medico
                    mensajeExito = "Médico eliminado correctamente.";
                }
            }
        }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Panel de Administración - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .tabs-admin { display: flex; gap: 10px; margin-bottom: 20px; flex-wrap: wrap; }
            .tab-btn { padding: 10px 20px; border-radius: 6px; text-decoration: none; font-weight: bold; background: #e2e8f0; color: var(--primary-color); transition: 0.2s; }
            .tab-btn.active { background: var(--primary-color); color: white; }
            .admin-grid { display: grid; grid-template-columns: 350px 1fr; gap: 25px; align-items: start; }
            @media (max-width: 900px) { .admin-grid { grid-template-columns: 1fr; } }
            .form-group { margin-bottom: 14px; }
            .form-group label { display: block; font-weight: bold; color: var(--primary-color); margin-bottom: 5px; font-size: 0.9rem; }
            .form-control { width: 100%; padding: 9px 12px; border: 1px solid #ccc; border-radius: 6px; box-sizing: border-box; font-size: 0.95rem; }
            .btn-primary { background: var(--primary-color); color: white; border: none; padding: 10px 16px; border-radius: 6px; font-weight: bold; cursor: pointer; width: 100%; }
            .btn-primary:hover { background: #003366; }
            .btn-sm { padding: 6px 10px; border-radius: 4px; font-size: 0.85rem; text-decoration: none; border: none; cursor: pointer; font-weight: 600; display: inline-block; }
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
                <h1 class="section-title" style="font-size: 2rem;">Administración MEDAL Health</h1>
            </div>

            <div class="tabs-admin">
                <a href="admin_panel.jsp?tab=hospitales" class="tab-btn <%= "hospitales".equals(tab) ? "active" : "" %>">Hospitales</a>
                <a href="admin_panel.jsp?tab=especialidades" class="tab-btn <%= "especialidades".equals(tab) ? "active" : "" %>">Especialidades</a>
                <a href="admin_panel.jsp?tab=medicos" class="tab-btn <%= "medicos".equals(tab) ? "active" : "" %>">Médicos</a>
            </div>

            <% if (mensajeError != null) { %>
                <div class="alerta-error"><%= mensajeError %></div>
            <% } %>
            <% if (mensajeExito != null) { %>
                <div class="alerta-exito"><%= mensajeExito %></div>
            <% } %>

            <%-- ====================================================== --%>
            <%-- PESTAÑA 1: HOSPITALES                                  --%>
            <%-- ====================================================== --%>
            <% if ("hospitales".equals(tab)) {
                String editId = request.getParameter("editId");
                String eNombre = "", eDir = "", eTel = "", eMun = "";
                if (editId != null) {
                    PreparedStatement psE = bd.preparar("SELECT * FROM Hospital WHERE idHospital = ?");
                    psE.setInt(1, Integer.parseInt(editId));
                    ResultSet rsE = psE.executeQuery();
                    if (rsE.next()) {
                        eNombre = rsE.getString("NombreHos");
                        eDir = rsE.getString("DireccionHos");
                        eTel = rsE.getString("TelefonoHos");
                        eMun = rsE.getString("MunicipioDelegacion");
                    }
                }
            %>
            <div class="admin-grid">
                <div class="card-panel">
                    <h3><%= editId != null ? "Editar Hospital" : "Agregar Hospital" %></h3>
                    <form method="POST" action="admin_panel.jsp?tab=hospitales">
                        <input type="hidden" name="accion" value="guardar_hospital">
                        <input type="hidden" name="idHospital" value="<%= editId != null ? editId : "" %>">
                        <div class="form-group">
                            <label>Nombre del Hospital:</label>
                            <input type="text" name="nombreHos" class="form-control" value="<%= eNombre %>" required>
                        </div>
                        <div class="form-group">
                            <label>Dirección:</label>
                            <input type="text" name="direccionHos" class="form-control" value="<%= eDir %>" required>
                        </div>
                        <div class="form-group">
                            <label>Teléfono:</label>
                            <input type="text" name="telefonoHos" class="form-control" value="<%= eTel %>" required>
                        </div>
                        <div class="form-group">
                            <label>Municipio o Delegación:</label>
                            <input type="text" name="municipioDelegacion" class="form-control" value="<%= eMun %>" required>
                        </div>
                        <button type="submit" class="btn-primary"><%= editId != null ? "Actualizar" : "Guardar Hospital" %></button>
                        <% if (editId != null) { %>
                            <a href="admin_panel.jsp?tab=hospitales" style="display:block; text-align:center; margin-top:10px;">Cancelar edición</a>
                        <% } %>
                    </form>
                </div>

                <div class="card-panel" style="overflow-x:auto;">
                    <h3>Hospitales Registrados</h3>
                    <table>
                        <thead>
                            <tr><th>Nombre</th><th>Dirección</th><th>Teléfono</th><th>Alcaldía/Municipio</th><th>Acciones</th></tr>
                        </thead>
                        <tbody>
                            <%
                                ResultSet rsH = bd.consulta("SELECT * FROM Hospital ORDER BY NombreHos");
                                while (rsH.next()) {
                                    int idH = rsH.getInt("idHospital");
                            %>
                            <tr>
                                <td><%= rsH.getString("NombreHos") %></td>
                                <td><%= rsH.getString("DireccionHos") %></td>
                                <td><%= rsH.getString("TelefonoHos") %></td>
                                <td><%= rsH.getString("MunicipioDelegacion") %></td>
                                <td style="white-space: nowrap;">
                                    <a href="admin_panel.jsp?tab=hospitales&editId=<%= idH %>" class="btn-sm btn-edit">Editar</a>
                                    <form method="POST" action="admin_panel.jsp?tab=hospitales" style="display:inline;" onsubmit="return confirm('¿Eliminar este hospital?');">
                                        <input type="hidden" name="accion" value="eliminar_hospital">
                                        <input type="hidden" name="idHospital" value="<%= idH %>">
                                        <button type="submit" class="btn-sm btn-del">Eliminar</button>
                                    </form>
                                </td>
                            </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>

            <%-- ====================================================== --%>
            <%-- PESTAÑA 2: ESPECIALIDADES                              --%>
            <%-- ====================================================== --%>
            <% } else if ("especialidades".equals(tab)) {
                String editId = request.getParameter("editId");
                String eNombre = "";
                if (editId != null) {
                    PreparedStatement psE = bd.preparar("SELECT * FROM Especialidad WHERE idEspecialidad = ?");
                    psE.setInt(1, Integer.parseInt(editId));
                    ResultSet rsE = psE.executeQuery();
                    if (rsE.next()) eNombre = rsE.getString("NombreEspecialidad");
                }
            %>
            <div class="admin-grid">
                <div class="card-panel">
                    <h3><%= editId != null ? "Editar Especialidad" : "Agregar Especialidad" %></h3>
                    <form method="POST" action="admin_panel.jsp?tab=especialidades">
                        <input type="hidden" name="accion" value="guardar_especialidad">
                        <input type="hidden" name="idEspecialidad" value="<%= editId != null ? editId : "" %>">
                        <div class="form-group">
                            <label>Nombre de la Especialidad:</label>
                            <input type="text" name="nombreEspecialidad" class="form-control" value="<%= eNombre %>" required>
                        </div>
                        <button type="submit" class="btn-primary"><%= editId != null ? "Actualizar" : "Guardar Especialidad" %></button>
                        <% if (editId != null) { %>
                            <a href="admin_panel.jsp?tab=especialidades" style="display:block; text-align:center; margin-top:10px;">Cancelar edición</a>
                        <% } %>
                    </form>
                </div>

                <div class="card-panel">
                    <h3>Especialidades Registradas</h3>
                    <table>
                        <thead>
                            <tr><th>ID</th><th>Especialidad</th><th>Acciones</th></tr>
                        </thead>
                        <tbody>
                            <%
                                ResultSet rsEsp = bd.consulta("SELECT * FROM Especialidad ORDER BY NombreEspecialidad");
                                while (rsEsp.next()) {
                                    int idE = rsEsp.getInt("idEspecialidad");
                            %>
                            <tr>
                                <td><%= idE %></td>
                                <td><%= rsEsp.getString("NombreEspecialidad") %></td>
                                <td>
                                    <a href="admin_panel.jsp?tab=especialidades&editId=<%= idE %>" class="btn-sm btn-edit">Editar</a>
                                    <form method="POST" action="admin_panel.jsp?tab=especialidades" style="display:inline;" onsubmit="return confirm('¿Eliminar esta especialidad?');">
                                        <input type="hidden" name="accion" value="eliminar_especialidad">
                                        <input type="hidden" name="idEspecialidad" value="<%= idE %>">
                                        <button type="submit" class="btn-sm btn-del">Eliminar</button>
                                    </form>
                                </td>
                            </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>

            <%-- ====================================================== --%>
            <%-- PESTAÑA 3: MÉDICOS                                     --%>
            <%-- ====================================================== --%>
            <% } else if ("medicos".equals(tab)) {
                String editId = request.getParameter("editId");
                String eNombre = "", eApellido = "", eCedula = "", eCorreo = "", eIdUsuario = "";
                int eIdEsp = 0;
                if (editId != null) {
                    PreparedStatement psE = bd.preparar("SELECT m.*, u.correo FROM Medico m JOIN Usuario u ON m.idUsuario = u.idUsuario WHERE m.idMedico = ?");
                    psE.setInt(1, Integer.parseInt(editId));
                    ResultSet rsE = psE.executeQuery();
                    if (rsE.next()) {
                        eNombre = rsE.getString("NombreMed");
                        eApellido = rsE.getString("ApellidoMed");
                        eCedula = rsE.getString("Cedula");
                        eIdEsp = rsE.getInt("idEspecialidad");
                        eCorreo = rsE.getString("correo");
                        eIdUsuario = String.valueOf(rsE.getInt("idUsuario"));
                    }
                }
            %>
            <div class="admin-grid">
                <div class="card-panel">
                    <h3><%= editId != null ? "Editar Médico" : "Registrar Médico" %></h3>
                    <form method="POST" action="admin_panel.jsp?tab=medicos">
                        <input type="hidden" name="accion" value="guardar_medico">
                        <input type="hidden" name="idMedico" value="<%= editId != null ? editId : "" %>">
                        <input type="hidden" name="idUsuario" value="<%= eIdUsuario %>">
                        <div class="form-group">
                            <label>Nombre(s):</label>
                            <input type="text" name="nombreMed" class="form-control" value="<%= eNombre %>" required>
                        </div>
                        <div class="form-group">
                            <label>Apellidos:</label>
                            <input type="text" name="apellidoMed" class="form-control" value="<%= eApellido %>" required>
                        </div>
                        <div class="form-group">
                            <label>Cédula Profesional:</label>
                            <input type="text" name="cedula" class="form-control" value="<%= eCedula %>" required>
                        </div>
                        <div class="form-group">
                            <label>Especialidad:</label>
                            <select name="idEspecialidad" class="form-control" required>
                                <option value="">-- Seleccionar --</option>
                                <%
                                    ResultSet rsListaEsp = bd.consulta("SELECT * FROM Especialidad ORDER BY NombreEspecialidad");
                                    while (rsListaEsp.next()) {
                                        int idOpt = rsListaEsp.getInt("idEspecialidad");
                                %>
                                    <option value="<%= idOpt %>" <%= idOpt == eIdEsp ? "selected" : "" %>><%= rsListaEsp.getString("NombreEspecialidad") %></option>
                                <% } %>
                            </select>
                        </div>
                        <div class="form-group">
                            <label>Correo de Acceso:</label>
                            <input type="email" name="correo" class="form-control" value="<%= eCorreo %>" required>
                        </div>
                        <div class="form-group">
                            <label>Contraseña <%= editId != null ? "(dejar vacío para no cambiar)" : "(mín. 6 caracteres)" %>:</label>
                            <input type="password" name="password" class="form-control" <%= editId == null ? "required minlength='6'" : "" %>>
                        </div>
                        <button type="submit" class="btn-primary"><%= editId != null ? "Actualizar Médico" : "Registrar Médico" %></button>
                        <% if (editId != null) { %>
                            <a href="admin_panel.jsp?tab=medicos" style="display:block; text-align:center; margin-top:10px;">Cancelar edición</a>
                        <% } %>
                    </form>
                </div>

                <div class="card-panel" style="overflow-x:auto;">
                    <h3>Médicos Registrados</h3>
                    <table>
                        <thead>
                            <tr><th>Médico</th><th>Cédula</th><th>Especialidad</th><th>Correo</th><th>Acciones</th></tr>
                        </thead>
                        <tbody>
                            <%
                                ResultSet rsM = bd.consulta("SELECT m.*, e.NombreEspecialidad, u.correo FROM Medico m JOIN Especialidad e ON m.idEspecialidad = e.idEspecialidad JOIN Usuario u ON m.idUsuario = u.idUsuario ORDER BY m.ApellidoMed");
                                while (rsM.next()) {
                                    int idM = rsM.getInt("idMedico");
                                    int idU = rsM.getInt("idUsuario");
                            %>
                            <tr>
                                <td>Dr(a). <%= rsM.getString("NombreMed") %> <%= rsM.getString("ApellidoMed") %></td>
                                <td><%= rsM.getString("Cedula") %></td>
                                <td><%= rsM.getString("NombreEspecialidad") %></td>
                                <td><%= rsM.getString("correo") %></td>
                                <td style="white-space: nowrap;">
                                    <a href="admin_panel.jsp?tab=medicos&editId=<%= idM %>" class="btn-sm btn-edit">Editar</a>
                                    <form method="POST" action="admin_panel.jsp?tab=medicos" style="display:inline;" onsubmit="return confirm('¿Eliminar este médico?');">
                                        <input type="hidden" name="accion" value="eliminar_medico">
                                        <input type="hidden" name="idMedico" value="<%= idM %>">
                                        <input type="hidden" name="idUsuario" value="<%= idU %>">
                                        <button type="submit" class="btn-sm btn-del">Eliminar</button>
                                    </form>
                                </td>
                            </tr>
                            <% } %>
                        </tbody>
                    </table>
                </div>
            </div>
            <% } %>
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