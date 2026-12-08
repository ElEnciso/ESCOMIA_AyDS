<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, java.util.UUID, conexion.Base, conexion.SeguridadUtil"%>
<%
    String mensajeError = null;
    String mensajeExito = null;
    String enlaceValidacion = null;

    String curp = request.getParameter("curp") != null ? request.getParameter("curp").trim().toUpperCase() : "";
    String nombre = request.getParameter("nombre") != null ? request.getParameter("nombre").trim() : "";
    String apellido = request.getParameter("apellido") != null ? request.getParameter("apellido").trim() : "";
    String telefono = request.getParameter("telefono") != null ? request.getParameter("telefono").trim() : "";
    String correo = request.getParameter("correo") != null ? request.getParameter("correo").trim().toLowerCase() : "";
    String password = request.getParameter("password");

    if ("POST".equalsIgnoreCase(request.getMethod())) {
        if (curp.isEmpty() || nombre.isEmpty() || apellido.isEmpty() || telefono.isEmpty() || correo.isEmpty() || password == null || password.isEmpty()) {
            mensajeError = "Todos los campos son obligatorios.";
        } else if (!SeguridadUtil.validarCURP(curp)) {
            mensajeError = "El CURP debe tener exactamente 18 caracteres y cumplir el formato oficial.";
        } else if (!SeguridadUtil.validarCorreo(correo)) {
            mensajeError = "El formato del correo electrónico no es válido.";
        } else if (password.length() < 6) {
            mensajeError = "La contraseña debe tener al menos 6 caracteres.";
        } else {
            Base bd = new Base();
            try {
                bd.conectar();
                PreparedStatement psCheck = bd.preparar("SELECT idUsuario FROM Usuario WHERE correo = ?");
                psCheck.setString(1, correo);
                ResultSet rs = psCheck.executeQuery();
                if (rs.next()) {
                    mensajeError = "Este correo electrónico ya está registrado.";
                } else {
                    bd.getConnection().setAutoCommit(false);
                    String token = UUID.randomUUID().toString();
                    String passHash = SeguridadUtil.hashSHA256(password);

                    PreparedStatement psUser = bd.preparar("INSERT INTO Usuario (correo, contrasenaHash, rol, estatus, tokenVerificacion) VALUES (?, ?, 'PACIENTE', 'PENDIENTE', ?)");
                    psUser.setString(1, correo);
                    psUser.setString(2, passHash);
                    psUser.setString(3, token);
                    psUser.executeUpdate();

                    ResultSet rsKeys = psUser.getGeneratedKeys();
                    int idUsuario = 0;
                    if (rsKeys.next()) idUsuario = rsKeys.getInt(1);

                    PreparedStatement psPac = bd.preparar("INSERT INTO Paciente (idUsuario, CURP, NombrePac, ApellidoPac, TelefonoPac) VALUES (?, ?, ?, ?, ?)");
                    psPac.setInt(1, idUsuario);
                    psPac.setString(2, SeguridadUtil.cifrar(curp));
                    psPac.setString(3, nombre);
                    psPac.setString(4, apellido);
                    psPac.setString(5, SeguridadUtil.cifrar(telefono));
                    psPac.executeUpdate();

                    bd.getConnection().commit();
                    mensajeExito = "Registro guardado con estatus PENDIENTE. Hemos enviado un enlace de validación a " + correo + ".";
                    enlaceValidacion = "validar_correo.jsp?token=" + token;
                }
            } catch (Exception e) {
                if (bd.getConnection() != null && !bd.getConnection().getAutoCommit()) {
                    bd.getConnection().rollback();
                }
                mensajeError = "Error al registrar en base de datos: " + e.getMessage();
            } finally {
                bd.cierraConexion();
            }
        }
    }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <meta name="viewport" content="width=device-width, initial-scale=1.0">
        <title>Registro de Paciente - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .auth-card { max-width: 520px; margin: 20px auto; }
            .form-group { margin-bottom: 16px; }
            .form-group label { display: block; font-weight: bold; color: var(--primary-color); margin-bottom: 6px; }
            .form-control { width: 100%; padding: 10px; border: 1px solid #ccc; border-radius: 6px; box-sizing: border-box; font-size: 1rem; }
            .btn-submit { width: 100%; padding: 12px; background: var(--primary-color); color: white; border: none; border-radius: 6px; font-weight: bold; font-size: 1rem; cursor: pointer; }
            .btn-submit:hover { background: #003366; }
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
            .alerta-exito { background: #d4edda; color: #155724; padding: 14px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #28a745; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="card-panel auth-card">
                <h2 class="section-title" style="font-size: 1.8rem; margin-bottom: 15px;">Registro de Paciente</h2>
                <p style="color: var(--text-light); font-size: 0.9rem;">Tus datos personales (CURP y teléfono) se almacenan cifrados conforme a las políticas de privacidad de MEDAL Health.</p>

                <% if (mensajeError != null) { %>
                    <div class="alerta-error"><%= mensajeError %></div>
                <% } %>

                <% if (mensajeExito != null) { %>
                    <div class="alerta-exito">
                        <p style="margin-top:0;"><%= mensajeExito %></p>
                        <a href="<%= enlaceValidacion %>" class="btn-tel" style="display:inline-block; margin-top:8px;">Confirmar correo ahora</a>
                    </div>
                <% } else { %>
                    <form method="POST" action="registro.jsp">
                        <div class="form-group">
                            <label for="curp">CURP (18 caracteres):</label>
                            <input type="text" id="curp" name="curp" maxlength="18" class="form-control" value="<%= curp %>" placeholder="Ej. ROPA901209HDFRRN01" required>
                        </div>
                        <div class="form-group">
                            <label for="nombre">Nombre(s):</label>
                            <input type="text" id="nombre" name="nombre" class="form-control" value="<%= nombre %>" required>
                        </div>
                        <div class="form-group">
                            <label for="apellido">Apellidos:</label>
                            <input type="text" id="apellido" name="apellido" class="form-control" value="<%= apellido %>" required>
                        </div>
                        <div class="form-group">
                            <label for="telefono">Teléfono de contacto (10 dígitos):</label>
                            <input type="tel" id="telefono" name="telefono" pattern="[0-9]{10}" class="form-control" value="<%= telefono %>" placeholder="5512345678" required>
                        </div>
                        <div class="form-group">
                            <label for="correo">Correo electrónico:</label>
                            <input type="email" id="correo" name="correo" class="form-control" value="<%= correo %>" required>
                        </div>
                        <div class="form-group">
                            <label for="password">Contraseña:</label>
                            <input type="password" id="password" name="password" minlength="6" class="form-control" required>
                        </div>
                        <button type="submit" class="btn-submit">Crear Cuenta</button>
                    </form>
                <% } %>
                <p style="text-align: center; margin-top: 15px;">¿Ya tienes cuenta? <a href="login.jsp">Inicia sesión aquí</a></p>
            </div>
        </main>
        <footer class="site-footer"><p>&copy; 2026 MEDAL Health</p></footer>
    </body>
</html>