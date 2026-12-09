package conexion;

import java.io.InputStream;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.util.Properties;

public class Base {
    
    private String usrBD;
    private String passBD;
    private String urlBD;
    private String driverClassName;
    private Connection conn = null;
    private Statement estancia;
    
    public Base() {
        this.driverClassName = "com.mysql.cj.jdbc.Driver";
        String defaultUrl = "jdbc:mysql://localhost:3306/hospital_citas?useSSL=false&serverTimezone=UTC&allowPublicKeyRetrieval=true";

        String envUrl = System.getenv("DB_URL");
        String envUser = System.getenv("DB_USER");
        String envPass = System.getenv("DB_PASS");

        if (envUrl != null && !envUrl.trim().isEmpty()) {
            this.urlBD = envUrl.trim();
            this.usrBD = (envUser != null && !envUser.trim().isEmpty()) ? envUser.trim() : "root";
            this.passBD = (envPass != null) ? envPass.trim() : "root";
            return;
        }

        try (InputStream in = Base.class.getClassLoader().getResourceAsStream("config.properties")) {
            if (in != null) {
                Properties props = new Properties();
                props.load(in);
                this.usrBD = props.getProperty("db.user", "root").trim();
                this.passBD = props.getProperty("db.password", "root").trim();
                this.urlBD = props.getProperty("db.url", defaultUrl).trim();
                return;
            }
        } catch (Exception e) {
            System.err.println("[Base] No se pudo cargar config.properties, usando valores por defecto: " + e.getMessage());
        }

        this.usrBD = "root";
        this.passBD = "root";
        this.urlBD = defaultUrl;
    }

    public void setUsuarioBD(String usuario) {
        this.usrBD = usuario;
    }

    public void setPassBD(String pass) {
        this.passBD = pass;
    }

    public void setUrlBD(String url) {
        this.urlBD = url;
    }

    public void setConn(Connection conn) {
        this.conn = conn;
    }

    public void setDriverClassName(String driverClassName) {
        this.driverClassName = driverClassName;
    }

    public String getUsrBD() {
        return usrBD;
    }

    public void setUsrBD(String usrBD) {
        this.usrBD = usrBD;
    }

    public Statement getEstancia() {
        return estancia;
    }

    public void setEstancia(Statement estancia) {
        this.estancia = estancia;
    }

    public Connection getConnection() {
        return this.conn;
    }
    
    public void conectar() throws SQLException {
        try {
            Class.forName(this.driverClassName);
            this.conn = DriverManager.getConnection(this.urlBD, this.usrBD, this.passBD);
        } catch (ClassNotFoundException e) {
            throw new SQLException("Error: No se encontró el Driver de MySQL en las librerías. " + e.getMessage());
        } catch (SQLException err) {
            throw new SQLException("Error al conectar a la base de datos: " + err.getMessage());
        }
    }

    public PreparedStatement preparar(String sql) throws SQLException {
        return this.conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
    }
    
    public void cierraConexion() throws SQLException {
        if (this.conn != null && !this.conn.isClosed()) {
            this.conn.close();
        }
    }
    
    public int insertar(String inserta) throws SQLException {
        Statement st = this.conn.createStatement();
        return st.executeUpdate(inserta);
    }
    
    public ResultSet consulta(String consulta) throws SQLException {
        this.estancia = this.conn.createStatement();
        return this.estancia.executeQuery(consulta);
    }
    
    public int edita(String editar) throws SQLException {
        Statement st = this.conn.createStatement();
        return st.executeUpdate(editar);
    }
}