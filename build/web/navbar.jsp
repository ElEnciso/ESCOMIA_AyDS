<%@page contentType="text/html" pageEncoding="UTF-8"%>
<%
    String rolUsuario = (String) session.getAttribute("rol");
    String nombreUsuario = (String) session.getAttribute("nombreUsuario");
%>
<link rel="stylesheet" href="css/navbar.css">
<nav class="navbar-hospital">
    <a href="Inicio.jsp" class="navbar-brand">
        Hospital <span>MEDAL</span>
    </a>
    <ul class="navbar-menu">
        <li><a href="Inicio.jsp#servicios">Servicios</a></li>
        <li><a href="hospitales.jsp">Hospitales</a></li>
        <li><a href="medicos.jsp">Médicos</a></li>

        <% if (rolUsuario == null) { %>
            <li><a href="registro.jsp">Registrarse</a></li>
            <li><a href="login.jsp">Iniciar Sesión</a></li>
        <% } else if ("PACIENTE".equals(rolUsuario)) { %>
            <li><a href="mis_citas.jsp">Mis Citas</a></li>
            <li><a href="logout.jsp">Cerrar Sesión (<%= nombreUsuario %>)</a></li>
        <% } else if ("MEDICO".equals(rolUsuario)) { %>
            <li><a href="Gestion_medico.jsp">Mi Agenda</a></li>
            <li><a href="citas_medico.jsp">Citas Programadas</a></li>
            <li><a href="logout.jsp">Cerrar Sesión (Dr. <%= nombreUsuario %>)</a></li>
        <% } else if ("ADMINISTRADOR".equals(rolUsuario)) { %>
            <li><a href="admin_panel.jsp">Administración</a></li>
            <li><a href="logout.jsp">Cerrar Sesión (Admin)</a></li>
        <% } %>
    </ul>
</nav>