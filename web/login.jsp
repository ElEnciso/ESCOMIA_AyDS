<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base, conexion.SeguridadUtil"%>
<%
    String error = null;
    if ("1".equals(request.getParameter("logout"))) {
        error = null;
    }

    if ("POST".equalsIgnoreCase(request.getMethod())) {
        String correo = request.getParameter("correo") != null ? request.getParameter("correo").trim().toLowerCase() : "";
        String password = request.getParameter("password");

        if (correo.isEmpty() || password == null || password.isEmpty()) {
            error = "Por favor completa correo y contraseña.";
        } else {
            Base bd = new Base();
            try {
                bd.conectar();
                PreparedStatement ps = bd.preparar("SELECT idUsuario, contrasenaHash, rol, estatus, intentosFallidos FROM Usuario WHERE correo = ?");
                ps.setString(1, correo);
                ResultSet rs = ps.executeQuery();

                if (!rs.next()) {
                    error = "Credenciales incorrectas.";
                } else {
                    int idUsuario = rs.getInt("idUsuario");
                    String hashGuardado = rs.getString("contrasenaHash");
                    String rol = rs.getString("rol");
                    String estatus = rs.getString("estatus");
                    int intentos = rs.getInt("intentosFallidos");

                    if (intentos >= 5) {
                        error = "Cuenta bloqueada temporalmente por superar el máximo de intentos fallidos (5).";
                    } else if (!"VALIDADO".equals(estatus)) {
                        error = "Tu cuenta aún está PENDIENTE de validación. Revisa el enlace de confirmación de tu correo.";
                    } else if (!hashGuardado.equals(SeguridadUtil.hashSHA256(password))) {
                        PreparedStatement psFail = bd.preparar("UPDATE Usuario SET intentosFallidos = intentosFallidos + 1 WHERE idUsuario = ?");
                        psFail.setInt(1, idUsuario);
                        psFail.executeUpdate();
                        error = "Credenciales incorrectas. Intento " + (intentos + 1) + " de 5.";
                    } else {
                        // Reiniciar intentos fallidos
                        PreparedStatement psReset = bd.preparar("UPDATE Usuario SET intentosFallidos = 0 WHERE idUsuario = ?");
                        psReset.setInt(1, idUsuario);
                        psReset.executeUpdate();

                        session.setAttribute("idUsuario", idUsuario);
                        session.setAttribute("correo", correo);
                        session.setAttribute("rol", rol);

                        if ("PACIENTE".equals(rol)) {
                            PreparedStatement psP = bd.preparar("SELECT idPaciente, NombrePac, ApellidoPac FROM Paciente WHERE idUsuario = ?");
                            psP.setInt(1, idUsuario);
                            ResultSet rsP = psP.executeQuery();
                            if (rsP.next()) {
                                session.setAttribute("idPaciente", rsP.getInt("idPaciente"));
                                session.setAttribute("nombreUsuario", rsP.getString("NombrePac"));
                            }
                            response.sendRedirect("Inicio.jsp");
                            return;
                        } else if ("MEDICO".equals(rol)) {
                            PreparedStatement psM = bd.preparar("SELECT idMedico, NombreMed, ApellidoMed FROM Medico WHERE idUsuario = ?");
                            psM.setInt(1, idUsuario);
                            ResultSet rsM = psM.executeQuery();
                            if (rsM.next()) {
                                session.setAttribute("idMedico", rsM.getInt("idMedico"));
                                session.setAttribute("nombreUsuario", rsM.getString("NombreMed") + " " + rsM.getString("ApellidoMed"));
                            }
                            response.sendRedirect("Gestion_medico.jsp");
                            return;
                        } else if ("ADMINISTRADOR".equals(rol)) {
                            session.setAttribute("nombreUsuario", "Administrador");
                            response.sendRedirect("admin_panel.jsp");
                            return;
                        }
                    }
                }
            } catch (Exception e) {
                error = "Error de conexión con la base de datos: " + e.getMessage();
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
        <title>Iniciar Sesión - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
        <link rel="icon" href="img/sepa.png"/>
        <style>
            .auth-card { max-width: 440px; margin: 30px auto; }
            .form-group { margin-bottom: 16px; }
            .form-group label { display: block; font-weight: bold; color: var(--primary-color); margin-bottom: 6px; }
            .form-control { width: 100%; padding: 10px; border: 1px solid #ccc; border-radius: 6px; box-sizing: border-box; font-size: 1rem; }
            .btn-submit { width: 100%; padding: 12px; background: var(--primary-color); color: white; border: none; border-radius: 6px; font-weight: bold; font-size: 1rem; cursor: pointer; }
            .alerta-error { background: #f8d7da; color: #721c24; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #dc3545; }
            .alerta-info { background: #d1ecf1; color: #0c5460; padding: 12px; border-radius: 6px; margin-bottom: 16px; border-left: 4px solid #17a2b8; }
        </style>
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="card-panel auth-card">
                <h2 class="section-title" style="font-size: 1.8rem; margin-bottom: 20px;">Iniciar Sesión</h2>

                <% if ("1".equals(request.getParameter("logout"))) { %>
                    <div class="alerta-info">Tu sesión se ha cerrado correctamente.</div>
                <% } %>
                <% if (error != null) { %>
                    <div class="alerta-error"><%= error %></div>
                <% } %>

                <form method="POST" action="login.jsp">
                    <div class="form-group">
                        <label for="correo">Correo electrónico:</label>
                        <input type="email" id="correo" name="correo" class="form-control" required>
                    </div>
                    <div class="form-group">
                        <label for="password">Contraseña:</label>
                        <input type="password" id="password" name="password" class="form-control" required>
                    </div>
                    <button type="submit" class="btn-submit">Entrar</button>
                </form>
                <p style="text-align: center; margin-top: 15px;">¿Aún no tienes cuenta? <a href="registro.jsp">Regístrate como paciente</a></p>
            </div>
        </main>
        <footer class="site-footer"><p>&copy; 2026 MEDAL Health</p></footer>
    </body>
</html>