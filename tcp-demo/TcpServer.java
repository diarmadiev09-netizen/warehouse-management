import java.io.*;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.atomic.AtomicInteger;

/**
 * Қойма тақырыбындағы көпклиентті TCP сервер (Socket / ServerSocket).
 *
 * Протокол — мәтіндік, бір жол = бір сұраныс (UTF-8):
 *   HELLO                → сәлемдесу
 *   STOCK <артикул>      → тауар қалдығы
 *   OUT <артикул> <саны> → қалдықты азайту (synchronized — бірнеше клиент үшін қауіпсіз)
 *   LIST                 → барлық тауарлар
 *   TIME                 → сервер уақыты
 *   BYE                  → байланысты жабу
 *   кез келген басқа мәтін → "Хабарлама қабылданды: ..."
 *
 * Іске қосу:  java TcpServer.java [порт]     (әдепкі 5050)
 */
public class TcpServer {

    private static final Map<String, Integer> STOCK = new ConcurrentHashMap<>(Map.of(
            "EL-1001", 98, "EL-1002", 52, "AT-3001", 13, "KM-4001", 26, "TX-6001", 13));
    private static final AtomicInteger CLIENTS = new AtomicInteger();

    public static void main(String[] args) throws IOException {
        int port = args.length > 0 ? Integer.parseInt(args[0]) : 5050;
        ExecutorService pool = Executors.newFixedThreadPool(10);      // бір уақытта 10 клиентке дейін

        try (ServerSocket server = new ServerSocket(port)) {
            log("Сервер іске қосылды, порт " + port + ". Клиенттерді күтуде...");
            while (true) {
                Socket socket = server.accept();                       // клиенттің қосылуын күту (блоктайды)
                int id = CLIENTS.incrementAndGet();
                log("Клиент #" + id + " қосылды: " + socket.getRemoteSocketAddress());
                pool.submit(() -> handle(socket, id));                 // әр клиент — жеке ағында
            }
        }
    }

    private static void handle(Socket socket, int id) {
        try (socket;
             BufferedReader in = new BufferedReader(new InputStreamReader(socket.getInputStream(), StandardCharsets.UTF_8));
             PrintWriter out = new PrintWriter(new OutputStreamWriter(socket.getOutputStream(), StandardCharsets.UTF_8), true)) {

            out.println("Қойма серверіне қош келдіңіз! Командалар: HELLO, STOCK <артикул>, OUT <артикул> <саны>, LIST, TIME, BYE");
            String line;
            while ((line = in.readLine()) != null) {
                log("Клиент #" + id + " → " + line);
                String reply = process(line.trim());
                out.println(reply);
                log("Клиент #" + id + " ← " + reply);
                if (line.trim().equalsIgnoreCase("BYE")) break;
            }
        } catch (IOException e) {
            log("Клиент #" + id + " қатесі: " + e.getMessage());
        }
        log("Клиент #" + id + " ажыратылды");
    }

    static String process(String line) {
        String[] p = line.split("\\s+");
        String cmd = p[0].toUpperCase();
        return switch (cmd) {
            case "HELLO" -> "Сәлем, клиент! Хабарлама қабылданды.";
            case "TIME" -> "Сервер уақыты: " + LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss"));
            case "LIST" -> "Тауарлар: " + new java.util.TreeMap<>(STOCK);
            case "STOCK" -> p.length < 2 ? "ҚАТЕ: артикул көрсетілмеген"
                    : STOCK.containsKey(p[1]) ? p[1] + " қалдығы: " + STOCK.get(p[1]) + " дана"
                    : "ҚАТЕ: " + p[1] + " тауары табылмады";
            case "OUT" -> issue(p);
            case "BYE" -> "Сау болыңыз!";
            default -> "Хабарлама қабылданды: " + line;
        };
    }

    /** Қалдықты атомарлы азайту: compute() бір кілтке параллель жазуды болдырмайды. */
    private static String issue(String[] p) {
        if (p.length < 3) return "ҚАТЕ: формат OUT <артикул> <саны>";
        int qty;
        try { qty = Integer.parseInt(p[2]); } catch (NumberFormatException e) { return "ҚАТЕ: саны бүтін сан болуы тиіс"; }
        if (qty <= 0) return "ҚАТЕ: саны оң болуы тиіс";
        if (!STOCK.containsKey(p[1])) return "ҚАТЕ: " + p[1] + " тауары табылмады";
        String[] result = new String[1];
        STOCK.compute(p[1], (k, v) -> {
            if (v < qty) { result[0] = "ҚАТЕ: қалдық жеткіліксіз (" + v + ")"; return v; }
            result[0] = "ОК: " + k + " −" + qty + ", қалдық " + (v - qty);
            return v - qty;
        });
        return result[0];
    }

    private static void log(String msg) {
        System.out.println("[" + LocalTime.now().format(DateTimeFormatter.ofPattern("HH:mm:ss")) + "] " + msg);
    }
}
