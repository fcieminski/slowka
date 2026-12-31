enum WIKDICT_QUERIES {
    static let TRANSLATIONS = """
        SELECT written_rep, lexentry, trans_list
        FROM translation
        WHERE is_good AND lexentry IS NOT NULL
        ORDER BY written_rep, lexentry, sense_num
        """
}
