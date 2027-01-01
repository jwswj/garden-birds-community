package main

import (
	"bytes"
	"encoding/binary"
	"fmt"
	"image"
	"image/png"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
)

const marker = "PRIVATE_FIXTURE_ONLY"

func TestViewer(t *testing.T) {
	token := strings.Repeat("a", 64)
	upstream := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Header.Get("Authorization") != "" || r.Header.Get("Cookie") != "" || strings.Contains(r.URL.RawQuery, marker) {
			t.Error("client data forwarded")
		}
		w.Header().Set("X-Private", marker)
		switch r.URL.Path {
		case "/api/v2/health":
			fmt.Fprint(w, marker)
		case "/api/v2/analytics/species/daily":
			fmt.Fprintf(w, `[{"scientific_name":"Avis ficta","common_name":"Sample","count":3,"source":"%s"}]`, marker)
		case "/api/v2/detections":
			fmt.Fprintf(w, `{"data":[{"id":5,"date":"2024-01-01","time":"01:02:03","scientificName":"Avis ficta","hasAudio":true,"clipName":"%s","source":{"url":"%s"},"verified":"%s"}]}`, marker, marker, marker)
		case "/api/v2/audio/5":
			w.Write(wave())
		case "/api/v2/audio/6":
			http.Redirect(w, r, "/"+marker, 302)
		case "/api/v2/audio/7":
			http.Error(w, marker, 500)
		case "/api/v2/media/image/Avis ficta":
			png.Encode(w, image.NewRGBA(image.Rect(0, 0, 10, 10)))
			fmt.Fprint(w, marker)
		default:
			t.Error("unexpected upstream request")
		}
	}))
	defer upstream.Close()
	s, err := newServer(upstream.URL, token)
	if err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		method, path string
		auth         bool
		code         int
		want         string
	}{
		{"GET", "health", false, 401, ""},
		{"GET", "health", true, 200, "gardenBirds"},
		{"POST", "health", true, 404, ""},
		{"GET", "settings", true, 404, ""},
		{"GET", "analytics/species/daily?date=2024-01-01&extra=" + marker, true, 200, "Sample"},
		{"GET", "detections?species=Avis%20ficta&date=2024-01-01", true, 200, `"hasAudio":true`},
		{"GET", "audio/5", true, 200, "RIFF"},
		{"GET", "audio/6", true, 502, ""},
		{"GET", "audio/7", true, 502, ""},
		{"GET", "media/image/Avis%20ficta", true, 200, "JFIF"},
	} {
		r := httptest.NewRequest(tc.method, "/api/v2/"+tc.path, nil)
		r.Header.Set("Cookie", "session="+marker)
		if tc.auth {
			r.Header.Set("Authorization", "Bearer "+token)
		}
		w := httptest.NewRecorder()
		s.ServeHTTP(w, r)
		if w.Code != tc.code || strings.Contains(w.Body.String(), marker) || strings.Contains(fmt.Sprint(w.Header()), marker) {
			t.Errorf("%s unexpected status or exposed private field (%d)", tc.path, w.Code)
		}
		if tc.want == "JFIF" {
			if !bytes.HasPrefix(w.Body.Bytes(), []byte{255, 216}) {
				t.Error("expected JPEG")
			}
		} else if !strings.Contains(w.Body.String(), tc.want) {
			t.Errorf("invalid result for %s", tc.path)
		}
	}
}
func wave() []byte {
	buf := new(bytes.Buffer)
	buf.WriteString("RIFF")
	binary.Write(buf, binary.LittleEndian, uint32(8036))
	buf.WriteString("WAVEfmt ")
	for _, v := range []any{uint32(16), uint16(1), uint16(1), uint32(8000), uint32(16000), uint16(2), uint16(16)} {
		binary.Write(buf, binary.LittleEndian, v)
	}
	buf.WriteString("data")
	binary.Write(buf, binary.LittleEndian, uint32(8000))
	buf.Write(make([]byte, 8000))
	return buf.Bytes()
}
