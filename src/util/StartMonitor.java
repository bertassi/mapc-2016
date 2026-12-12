package util;

import java.awt.BorderLayout;
import java.awt.Color;
import java.awt.Component;
import java.awt.Container;
import java.awt.Font;
import java.lang.reflect.Method;
import java.rmi.NotBoundException;
import java.rmi.RemoteException;
import javax.swing.Box;
import javax.swing.JButton;
import javax.swing.JFrame;
import javax.swing.JPanel;
import javax.swing.SwingUtilities;
import org.w3c.dom.Document;

import massim.competition2015.monitor.GraphMonitor;
import massim.test.InvalidConfigurationException;

public class StartMonitor {

	public static void main(String[] args) throws InvalidConfigurationException {
		boolean managedRun = args.length == 1 && "--cleanup-on-exit".equals(args[0]);
		String[] monitorArgs = args.length == 0 || managedRun
			? new String[] { "-rmihost", "localhost", "-rmiport", "1099" }
			: args;

		ThrottledGraphMonitor monitor = new ThrottledGraphMonitor(monitorArgs);
		SwingUtilities.invokeLater(() -> attachButton(monitor, managedRun));
		monitor.startLoop();
	}

	/**
	 * Throttles the legacy monitor's RMI polling without replacing the original JAR.
	 */
	private static class ThrottledGraphMonitor extends GraphMonitor {
		private static final long serialVersionUID = 1L;
		private long lastPollMs = 0L;

		ThrottledGraphMonitor(String[] args) {
			super(args);
		}

		@Override
		protected Document getRMIObject(String host, int port, String service)
				throws RemoteException, NotBoundException {
			long elapsed = System.currentTimeMillis() - lastPollMs;
			if (elapsed < 180L) {
				try {
					Thread.sleep(180L - elapsed);
				} catch (InterruptedException e) {
					Thread.currentThread().interrupt();
				}
			}
			lastPollMs = System.currentTimeMillis();
			return super.getRMIObject(host, port, service);
		}

		void startLoop() {
			try {
				Method m = GraphMonitor.class.getDeclaredMethod("runMonitor");
				m.setAccessible(true);
				m.invoke(this);
			} catch (Exception e) {
				throw new RuntimeException("Falha ao iniciar GraphMonitor", e);
			}
		}
	}

	private static void attachButton(JFrame frame, boolean managedRun) {
		frame.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);
		Container content = frame.getContentPane();
		JPanel menuBar = findNorthMenuPanel(content);
		if (menuBar == null) {
			return;
		}
		JButton stopBtn = new JButton(managedRun ? "Encerrar e Limpar" : "Fechar monitor");
		stopBtn.setBackground(new Color(220, 38, 38));
		stopBtn.setForeground(Color.WHITE);
		stopBtn.setOpaque(true);
		stopBtn.setBorderPainted(false);
		stopBtn.setFocusPainted(false);
		stopBtn.setFont(stopBtn.getFont().deriveFont(Font.BOLD));
		stopBtn.addActionListener(e -> System.exit(0));

		menuBar.add(Box.createHorizontalStrut(12));
		menuBar.add(stopBtn);
		menuBar.revalidate();
		menuBar.repaint();
	}

	private static JPanel findNorthMenuPanel(Container root) {
		for (Component c : root.getComponents()) {
			if (c instanceof JPanel) {
				JPanel p = (JPanel) c;
				if (p.getLayout() instanceof BorderLayout) {
					Component north = ((BorderLayout) p.getLayout()).getLayoutComponent(BorderLayout.NORTH);
					if (north instanceof JPanel) {
						return (JPanel) north;
					}
				}
			}
		}
		return null;
	}
}
