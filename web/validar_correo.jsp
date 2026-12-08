<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%@page import="java.sql.*, conexion.Base"%>
<%
    String token = request.getParameter("token");
    String resultado = "Token de verificación no proporcionado.";
    boolean exito = false;

    if (token != null && !token.trim().isEmpty()) {
        Base bd = new Base();
        try {
            bd.conectar();
            PreparedStatement ps = bd.preparar("UPDATE Usuario SET estatus = 'VALIDADO', tokenVerificacion = NULL WHERE tokenVerificacion = ? AND estatus = 'PENDIENTE'");
            ps.setString(1, token.trim());
            int filas = ps.executeUpdate();
            if (filas > 0) {
                exito = true;
                resultado = "¡Tu correo ha sido validado con éxito! Ya puedes iniciar sesión en MEDAL Health.";
            } else {
                resultado = "El enlace de verificación es inválido o tu cuenta ya fue validada previamente.";
            }
        } catch (Exception e) {
            resultado = "Error al validar la cuenta: " + e.getMessage();
        } finally {
            bd.cierraConexion();
        }
    }
%>
<!DOCTYPE html>
<html lang="es">
    <head>
        <meta charset="UTF-8">
        <title>Validación de Correo - MEDAL Health</title>
        <link rel="stylesheet" href="css/estilos.css">
    </head>
    <body>
        <header><jsp:include page="navbar.jsp"/></header>
        <main class="container">
            <div class="card-panel" style="max-width: 500px; margin: 40px auto; text-align: center;">
                <h2><%= exito ? "Cuenta Validada" : "Aviso de Verificación" %></h2>
                <p><%= resultado %></p>
                <a href="login.jsp" class="btn-tel" style="display:inline-block; margin-top:15px;">Ir a Iniciar Sesión</a>
            </div>
        </main>
    </body>
</html>