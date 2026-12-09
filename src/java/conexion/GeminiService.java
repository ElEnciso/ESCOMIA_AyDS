package conexion;

import java.io.InputStream;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.time.Duration;
import java.util.Properties;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

public class GeminiService {

    private static final String API_KEY = cargarApiKey();

    private static final String ENDPOINT =
            "https://generativelanguage.googleapis.com/v1beta/models/gemini-3.5-flash-lite:generateContent?key=";

    private static final ExecutorService COLA_IA = Executors.newFixedThreadPool(1);
    private static final HttpClient HTTP = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(10))
            .build();

    private static String cargarApiKey() {
        String envKey = System.getenv("GEMINI_API_KEY");
        if (envKey != null && !envKey.trim().isEmpty()) {
            return envKey.trim();
        }
        try (InputStream in = GeminiService.class.getClassLoader().getResourceAsStream("config.properties")) {
            if (in != null) {
                Properties props = new Properties();
                props.load(in);
                return props.getProperty("gemini.api.key", "").trim();
            }
        } catch (Exception e) {
            System.err.println("[GeminiService] No se pudo leer config.properties: " + e.getMessage());
        }
        return "";
    }

    public static void encolarProcesamientoResena(final int idResena, final int idMedico, final int idHospital) {
        COLA_IA.submit(() -> {
            procesarResenaEnSegundoPlano(idResena, idMedico, idHospital);
        });
    }

    private static void procesarResenaEnSegundoPlano(int idResena, int idMedico, int idHospital) {
        Base bd = new Base();
        try {
            System.out.println("[GeminiService] Iniciando análisis para reseña #" + idResena + " | Key cargada: " + (!API_KEY.isEmpty()));
            bd.conectar();

            PreparedStatement psRes = bd.preparar("SELECT comentario, calificacion FROM Resena WHERE idResena = ?");
            psRes.setInt(1, idResena);
            ResultSet rs = psRes.executeQuery();
            if (!rs.next()) return;

            String comentario = rs.getString("comentario");
            int calificacion = rs.getInt("calificacion");

            String promptClasif =
                "Clasifica la siguiente reseña médica (calificación " + calificacion + "/5). " +
                "Responde ÚNICAMENTE con dos líneas exactas sin markdown ni texto extra:\n" +
                "CATEGORIA: <una de: Trato del médico, Tiempo de espera, Instalaciones, Limpieza, Costo>\n" +
                "SENTIMIENTO: <uno de: Positivo, Neutro, Negativo>\n\n" +
                "Reseña: \"" + comentario.replace("\"", "'") + "\"";

            String respuestaClasif = llamarGemini(promptClasif);
            if (respuestaClasif != null) {
                String categoria = extraerValor(respuestaClasif, "CATEGORIA", "Trato del médico");
                String sentimiento = extraerValor(respuestaClasif, "SENTIMIENTO", "Neutro");

                PreparedStatement psUpdRes = bd.preparar(
                    "UPDATE Resena SET categoria = ?, sentimiento = ?, procesadaIA = TRUE WHERE idResena = ?"
                );
                psUpdRes.setString(1, categoria);
                psUpdRes.setString(2, sentimiento);
                psUpdRes.setInt(3, idResena);
                psUpdRes.executeUpdate();
            }

            actualizarResumenEntidad(bd, "Medico", "idMedico", idMedico);
            actualizarResumenEntidad(bd, "Hospital", "idHospital", idHospital);

        } catch (Exception e) {
            System.err.println("[GeminiService] Error en procesamiento asíncrono: " + e.getMessage());
        } finally {
            try {
                bd.cierraConexion();
            } catch (Exception ignored) {}
        }
    }

    private static void actualizarResumenEntidad(Base bd, String tabla, String campoId, int idValor) {
        try {
            PreparedStatement psLista = bd.preparar(
                "SELECT calificacion, comentario FROM Resena WHERE " + campoId + " = ? ORDER BY fecha DESC LIMIT 20"
            );
            psLista.setInt(1, idValor);
            ResultSet rs = psLista.executeQuery();

            StringBuilder opiniones = new StringBuilder();
            int count = 0;
            while (rs.next()) {
                count++;
                opiniones.append("- (").append(rs.getInt("calificacion")).append("/5): ")
                         .append(rs.getString("comentario")).append("\n");
            }
            if (count == 0) return;

            String promptResumen =
                "Genera un resumen ejecutivo breve (máximo 3 oraciones en español, tono objetivo) " +
                "sintetizando las opiniones de los pacientes sobre este " + tabla.toLowerCase() + ":\n\n" +
                opiniones.toString();

            String resumen = llamarGemini(promptResumen);
            if (resumen != null && !resumen.trim().isEmpty()) {
                PreparedStatement psUpd = bd.preparar(
                    "UPDATE " + tabla + " SET resumenIA = ? WHERE " + campoId + " = ?"
                );
                psUpd.setString(1, resumen.trim());
                psUpd.setInt(2, idValor);
                psUpd.executeUpdate();
            }
        } catch (Exception e) {
            System.err.println("[GeminiService] Error al resumir " + tabla + ": " + e.getMessage());
        }
    }

    private static String llamarGemini(String prompt) {
        if (API_KEY == null || API_KEY.isEmpty() || API_KEY.startsWith("PON_AQUI") || "TU_API_KEY_DE_GEMINI".equals(API_KEY)) {
            return null;
        }

        String escaped = prompt
                .replace("\\", "\\\\")
                .replace("\"", "\\\"")
                .replace("\n", "\\n")
                .replace("\r", "");

        String jsonBody = "{\"contents\":[{\"parts\":[{\"text\":\"" + escaped + "\"}]}]," +
              "\"generationConfig\":{\"maxOutputTokens\":3000,\"temperature\":0.3}}";

        for (int intento = 1; intento <= 3; intento++) {
            try {
                HttpRequest request = HttpRequest.newBuilder()
                        .uri(URI.create(ENDPOINT + API_KEY))
                        .timeout(Duration.ofSeconds(20))
                        .header("Content-Type", "application/json")
                        .POST(HttpRequest.BodyPublishers.ofString(jsonBody, StandardCharsets.UTF_8))
                        .build();

                HttpResponse<String> response = HTTP.send(request, HttpResponse.BodyHandlers.ofString());
                int status = response.statusCode();

                if (status == 200) {
                    return extraerTextoJsonGemini(response.body());
                } else if ((status == 503 || status == 429) && intento < 3) {
                    System.err.println("[GeminiService] HTTP " + status + " en intento " + intento + ", reintentando en 2s...");
                    Thread.sleep(2000L * intento);
                } else {
                    System.err.println("[GeminiService] HTTP " + status + ": " + response.body());
                    return null;
                }
            } catch (InterruptedException ie) {
                Thread.currentThread().interrupt();
                return null;
            } catch (Exception e) {
                System.err.println("[GeminiService] Fallo HTTP con API Gemini (intento " + intento + "): " + e.getMessage());
                if (intento == 3) return null;
            }
        }
        return null;
    }

    private static String extraerTextoJsonGemini(String json) {
        Pattern p = Pattern.compile("\"text\"\\s*:\\s*\"((?:[^\"\\\\]|\\\\.)*)\"");
        Matcher m = p.matcher(json);
        if (m.find()) {
            return m.group(1)
                    .replace("\\n", "\n")
                    .replace("\\\"", "\"")
                    .replace("\\\\", "\\");
        }
        return null;
    }

    private static String extraerValor(String texto, String clave, String defecto) {
        for (String linea : texto.split("\n")) {
            if (linea.toUpperCase().startsWith(clave + ":")) {
                return linea.substring(clave.length() + 1).trim();
            }
        }
        return defecto;
    }
}