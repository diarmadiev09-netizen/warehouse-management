import java.io.*;
import java.net.Socket;
import java.nio.charset.StandardCharsets;

/**
 * TCP клиент: серверге қосылып, мәтіндік хабарламалар жібереді және жауап қабылдайды.
 *
 * Іске қосу:
 *   java TcpClient.java                       → интерактивті режим (пернетақтадан)
 *   java TcpClient.java localhost 5050 "Сәлем, сервер!" "STOCK EL-1001" BYE   → сценарий режимі
 */
public class TcpClient {

    public static void main(String[] args) throws IOException {
        String host = args.length > 0 ? args[0] : "localhost";
        int port = args.length > 1 ? Integer.parseInt(args[1]) : 5050;

        try (Socket socket = new Socket(host, port);                       // TCP байланыс орнату (3-way handshake)
             BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream(), StandardCharsets.UTF_8));
             PrintWriter out = new PrintWriter(new OutputStreamWriter(socket.getOutputStream(), StandardCharsets.UTF_8), true)) {

            System.out.println("Серверге қосылды: " + socket.getRemoteSocketAddress());
            System.out.println("Server: " + in.readLine());              // сәлемдесу хабарламасы

            if (args.length > 2) {                                       // сценарий режимі
                for (int i = 2; i < args.length; i++) {
                    exchange(args[i], in, out);
                }
                return;
            }
            BufferedReader keyboard = new BufferedReader(new InputStreamReader(System.in, StandardCharsets.UTF_8));
            String line;
            System.out.print("> ");
            while ((line = keyboard.readLine()) != null) {
                if (line.isBlank()) { System.out.print("> "); continue; }
                exchange(line, in, out);
                if (line.trim().equalsIgnoreCase("BYE")) break;
                System.out.print("> ");
            }
        }
    }

    private static void exchange(String msg, BufferedReader in, PrintWriter out) throws IOException {
        System.out.println("Client: " + msg);
        out.println(msg);                                                // серверге жіберу
        System.out.println("Server: " + in.readLine());                  // жауапты қабылдау
    }
}
