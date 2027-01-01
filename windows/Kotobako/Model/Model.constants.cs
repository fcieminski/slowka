using System.Collections.Generic;
using Kotobako.Server;

namespace Kotobako.Model;

internal static class NOTICE_TEXTS
{
    public const string ADDED = "Dodano do listy";
    public const string KNOWN = "Masz już to słowo";
    public const string KNOWN_LEARNED = "Masz już to słowo w „Umiem”";
    public const string WITH_SENTENCE = ", dopisano zdanie";
    public const string CHECK_LANGUAGE = ". Sprawdź język";
    public const string NO_MEANING = "Nie ma w słowniku. Wpisz znaczenie na stronie.";
    public const string NOTHING_SELECTED = "Nie widzę zaznaczonego tekstu. Zaznacz słowo i wciśnij skrót jeszcze raz.";
    public const string TOO_MUCH_SELECTED = "Zaznaczono za dużo tekstu. Zaznacz jedno słowo albo jedno zdanie.";
    public const string WAITING_WORDS_SAVED = "Zapisano słowa, które czekały: ";
    public const string WAITING_STOPPED =
        "Nie wszystko zapisało się samo. Kliknij ikonę Kotobako przy zegarze i zobacz, co czeka.";
    public const string NOT_SAVED_ON_DISK = "Nie udało się zapisać pliku na tym komputerze: ";

    public static readonly IReadOnlyDictionary<ServerFailure, string> WAITS = new Dictionary<ServerFailure, string>
    {
        [ServerFailure.Unreachable] = "Brak połączenia ze stroną. Zaznaczenie czeka i wyśle się samo.",
        [ServerFailure.SignedOut] = "Zaloguj się, żeby zapisać słowo. Do tego czasu zaznaczenie czeka.",
        [ServerFailure.NotKotobako] = "Strona odpowiedziała inaczej niż zwykle. Zaznaczenie czeka i wyśle się później.",
    };
}
