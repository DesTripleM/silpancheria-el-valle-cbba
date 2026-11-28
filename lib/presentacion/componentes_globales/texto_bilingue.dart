abstract final class TextoBilingue {
  static String mostrar(bool esIngles, String espanol, String ingles) =>
      esIngles ? ingles : espanol;
}
