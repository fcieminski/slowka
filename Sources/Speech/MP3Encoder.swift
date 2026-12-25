import CLame
import Foundation

extension Sound {
    func mp3() -> Data {
        let lame = lame_init()
        defer { lame_close(lame) }
        lame_set_in_samplerate(lame, Int32(sampleRate))
        lame_set_num_channels(lame, 1)
        lame_set_mode(lame, MONO)
        lame_set_brate(lame, MP3.BITRATE_KBPS)
        lame_set_quality(lame, MP3.QUALITY)
        lame_init_params(lame)

        let maxEncodedLength = Int(Double(samples.count) * MP3.MAX_BYTES_PER_SAMPLE)
        var bytes = [UInt8](repeating: 0, count: maxEncodedLength + 2 * MP3.RESERVED_BYTES_PER_CALL)
        let capacity = Int32(bytes.count)
        let encoded = Int(lame_encode_buffer_ieee_float(lame, samples, nil, Int32(samples.count), &bytes, capacity))
        let flushed = bytes.withUnsafeMutableBufferPointer { buffer in
            Int(lame_encode_flush(lame, buffer.baseAddress! + encoded, capacity - Int32(encoded)))
        }
        lame_get_lametag_frame(lame, &bytes, bytes.count)
        return Data(bytes.prefix(encoded + flushed))
    }
}
