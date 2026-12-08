package conexion;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.util.Base64;
import java.util.regex.Pattern;
import javax.crypto.Cipher;
import javax.crypto.spec.SecretKeySpec;

public class SeguridadUtil {

    private static final String CLAVE_AES = "MedalHealth2026!"; // Exactamente 16 bytes (128 bits)
    private static final Pattern REGEX_CURP = Pattern.compile("^[A-Z]{4}\\d{6}[HM][A-Z]{5}[0-9A-Z]\\d$");
    private static final Pattern REGEX_CORREO = Pattern.compile("^[A-Za-z0-9+_.-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,}$");

    public static boolean validarCURP(String curp) {
        if (curp == null) return false;
        String limpio = curp.trim().toUpperCase();
        return limpio.length() == 18 && REGEX_CURP.matcher(limpio).matches();
    }

    public static boolean validarCorreo(String correo) {
        if (correo == null) return false;
        return REGEX_CORREO.matcher(correo.trim()).matches();
    }

    public static String hashSHA256(String texto) {
        try {
            MessageDigest md = MessageDigest.getInstance("SHA-256");
            byte[] hash = md.digest(texto.getBytes(StandardCharsets.UTF_8));
            StringBuilder hex = new StringBuilder();
            for (byte b : hash) {
                hex.append(String.format("%02x", b));
            }
            return hex.toString();
        } catch (Exception e) {
            throw new RuntimeException("Error al generar hash", e);
        }
    }

    public static String cifrar(String datoPlano) {
        if (datoPlano == null || datoPlano.isEmpty()) return "";
        try {
            SecretKeySpec key = new SecretKeySpec(CLAVE_AES.getBytes(StandardCharsets.UTF_8), "AES");
            Cipher cipher = Cipher.getInstance("AES/ECB/PKCS5Padding");
            cipher.init(Cipher.ENCRYPT_MODE, key);
            byte[] cifrado = cipher.doFinal(datoPlano.getBytes(StandardCharsets.UTF_8));
            return Base64.getEncoder().encodeToString(cifrado);
        } catch (Exception e) {
            throw new RuntimeException("Error al cifrar dato sensible", e);
        }
    }

    public static String descifrar(String datoCifrado) {
        if (datoCifrado == null || datoCifrado.isEmpty()) return "";
        try {
            SecretKeySpec key = new SecretKeySpec(CLAVE_AES.getBytes(StandardCharsets.UTF_8), "AES");
            Cipher cipher = Cipher.getInstance("AES/ECB/PKCS5Padding");
            cipher.init(Cipher.DECRYPT_MODE, key);
            byte[] descifrado = cipher.doFinal(Base64.getDecoder().decode(datoCifrado));
            return new String(descifrado, StandardCharsets.UTF_8);
        } catch (Exception e) {
            return "[Dato Protegido]";
        }
    }

    public static String ofuscarTexto(String texto) {
        if (texto == null || texto.length() < 4) return "****";
        return texto.substring(0, 2) + "******" + texto.substring(texto.length() - 2);
    }
}