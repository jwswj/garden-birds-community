package main

import (
	"bytes"
	"context"
	"crypto/subtle"
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/jpeg"
	_ "image/png"
	"io"
	"log"
	"net/http"
	"net/url"
	"os"
	"os/exec"
	"regexp"
	"strings"
	"time"
)

// Never forward arbitrary upstream requests, response bodies, errors or headers.
// Only these data types cross the boundary between BirdNET-Go and the viewer.
type Bird struct {
	Scientific string `json:"scientific_name"`
	Common     string `json:"common_name"`
	Count      int    `json:"count"`
	Hourly     []int  `json:"hourly_counts,omitempty"`
}
type Clip struct {
	ID         int     `json:"id"`
	Day        string  `json:"date"`
	Time       string  `json:"time"`
	Scientific string  `json:"scientificName"`
	Verified   string  `json:"verified,omitempty"`
	Confidence float64 `json:"confidence"`
	HasAudio   bool    `json:"hasAudio"`
}
type Credit struct {
	Author   string `json:"authorName"`
	License  string `json:"licenseName"`
	Provider string `json:"sourceProvider"`
}

type server struct {
	root, token string
	client      *http.Client
	slots       chan struct{}
}

func newServer(root, key string) (*server, error) {
	u, err := url.Parse(root)
	if err != nil || u.Hostname() == "" || (u.Scheme != "http" && u.Scheme != "https") || u.User != nil || u.RawQuery != "" || u.Fragment != "" || (u.Path != "" && u.Path != "/") {
		return nil, errors.New("BIRDNET_ORIGIN must be an HTTP(S) origin without credentials")
	}
	if !regexp.MustCompile("^[0-9a-f]{64}$").MatchString(key) {
		return nil, errors.New("generate a 32-byte hex viewer key first")
	}
	c := &http.Client{Timeout: 15 * time.Second, Transport: &http.Transport{MaxIdleConnsPerHost: 8, IdleConnTimeout: time.Minute},
		CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	return &server{strings.TrimSuffix(root, "/") + "/api/v2/", key, c, make(chan struct{}, 8)}, nil
}

var species = regexp.MustCompile("^[A-Z][a-z]{1,40} [a-z]{1,40}( [a-z]{1,40})?$")
var label = regexp.MustCompile("^[\\p{L}\\p{M}0-9 _'’().,©&+–-]{1,120}$")
var audioPath = regexp.MustCompile("^audio/[1-9][0-9]{0,17}$")
var clock = regexp.MustCompile("^[0-9]{2}:[0-9]{2}:[0-9]{2}$")

func (s *server) read(ctx context.Context, path string, q url.Values, limit int64) ([]byte, bool) {
	u := s.root + path
	if len(q) > 0 {
		u += "?" + q.Encode()
	}
	req, err := http.NewRequestWithContext(ctx, "GET", u, nil)
	if err != nil {
		return nil, false
	}
	res, err := s.client.Do(req)
	if err != nil {
		return nil, false
	}
	defer res.Body.Close()
	if res.StatusCode != 200 {
		return nil, false
	}
	b, err := io.ReadAll(io.LimitReader(res.Body, limit+1))
	return b, err == nil && int64(len(b)) <= limit
}
func send(w http.ResponseWriter, v any) {
	w.Header().Set("Content-Type", "application/json")
	_ = json.NewEncoder(w).Encode(v)
}
func (s *server) ServeHTTP(w http.ResponseWriter, r *http.Request) {
	w.Header().Set("Cache-Control", "no-store")
	w.Header().Set("X-Content-Type-Options", "nosniff")
	if subtle.ConstantTimeCompare([]byte(r.Header.Get("Authorization")), []byte("Bearer "+s.token)) != 1 {
		w.WriteHeader(401)
		return
	}
	if r.Method != "GET" || !strings.HasPrefix(r.URL.Path, "/api/v2/") {
		w.WriteHeader(404)
		return
	}
	select {
	case s.slots <- struct{}{}:
		defer func() { <-s.slots }()
	default:
		w.WriteHeader(429)
		return
	}
	path := strings.TrimPrefix(r.URL.Path, "/api/v2/")
	q := r.URL.Query()
	day := q.Get("date")
	name := q.Get("species")
	_, dayErr := time.Parse(time.DateOnly, day)
	ctx, cancel := context.WithTimeout(r.Context(), 20*time.Second)
	defer cancel()
	switch {
	case path == "health":
		if _, ok := s.read(ctx, "health", nil, 1<<20); ok {
			send(w, map[string]int{"gardenBirds": 1})
			return
		}
	case path == "analytics/species/daily" && dayErr == nil:
		b, ok := s.read(ctx, path, url.Values{"date": {day}}, 4<<20)
		var all []Bird
		if ok && json.Unmarshal(b, &all) == nil {
			out := []Bird{}
			for _, v := range all {
				if !species.MatchString(v.Scientific) {
					continue
				}
				if !label.MatchString(v.Common) {
					v.Common = ""
				}
				if len(v.Hourly) != 24 {
					v.Hourly = nil
				}
				out = append(out, v)
			}
			send(w, out)
			return
		}
	case path == "detections" && dayErr == nil && species.MatchString(name):
		b, ok := s.read(ctx, path, url.Values{"date": {day}, "species": {name}, "queryType": {"species"}, "numResults": {"50"}}, 4<<20)
		var page struct {
			Data []struct {
				Clip
				Filename  string `json:"clipName"`
				Available *bool  `json:"hasAudio"`
			}
		}
		if ok && json.Unmarshal(b, &page) == nil {
			out := []Clip{}
			for _, row := range page.Data {
				v := row.Clip
				if v.Day != day || v.Scientific != name || !clock.MatchString(v.Time) || v.ID <= 0 {
					continue
				}
				if v.Verified != "correct" && v.Verified != "false_positive" {
					v.Verified = ""
				}
				v.HasAudio = row.Available != nil && *row.Available || row.Available == nil && row.Filename != ""
				out = append(out, v)
			}
			send(w, map[string][]Clip{"data": out})
			return
		}
	case path == "media/species-image/info" && species.MatchString(q.Get("name")):
		b, ok := s.read(ctx, path, url.Values{"name": {q.Get("name")}}, 64<<10)
		var c Credit
		if ok && json.Unmarshal(b, &c) == nil && label.MatchString(c.Author) && label.MatchString(c.License) && label.MatchString(c.Provider) {
			send(w, c)
			return
		}
		w.WriteHeader(404)
		return
	case strings.HasPrefix(path, "media/image/") && species.MatchString(strings.TrimPrefix(path, "media/image/")):
		b, ok := s.read(ctx, "media/image/"+url.PathEscape(strings.TrimPrefix(path, "media/image/")), nil, 8<<20)
		cfg, _, err := image.DecodeConfig(bytes.NewReader(b))
		if ok && err == nil && int64(cfg.Width)*int64(cfg.Height) <= 12000000 {
			if im, _, err := image.Decode(bytes.NewReader(b)); err == nil {
				w.Header().Set("Content-Type", "image/jpeg")
				_ = jpeg.Encode(w, im, &jpeg.Options{Quality: 90})
				return
			}
		}
		w.WriteHeader(404)
		return
	case audioPath.MatchString(path):
		if b, ok := s.read(ctx, path, nil, 16<<20); ok {
			// Decode only a local pipe. Strip tags, artwork, chapters and other streams.
			cmd := exec.CommandContext(ctx, "ffmpeg", "-v", "error", "-nostdin", "-protocol_whitelist", "pipe", "-i", "pipe:0", "-map", "0:a:0", "-map_metadata", "-1", "-map_chapters", "-1", "-t", "60", "-ac", "1", "-ar", "48000", "-f", "wav", "pipe:1")
			cmd.Stdin = bytes.NewReader(b)
			if pcm, err := cmd.Output(); err == nil && len(pcm) > 80 {
				w.Header().Set("Content-Type", "audio/wav")
				_, _ = w.Write(pcm)
				return
			}
		}
	default:
		w.WriteHeader(404)
		return
	}
	w.WriteHeader(502)
}
func main() {
	data, err := os.ReadFile("/run/secrets/viewer")
	if err != nil {
		log.Fatal("viewer key unavailable")
	}
	handler, err := newServer(os.Getenv("BIRDNET_ORIGIN"), strings.TrimSpace(string(data)))
	if err != nil {
		log.Fatal(err)
	}
	srv := http.Server{Addr: ":8090", Handler: handler, ReadHeaderTimeout: 5 * time.Second, WriteTimeout: 25 * time.Second, IdleTimeout: 45 * time.Second, MaxHeaderBytes: 8192, ErrorLog: log.New(io.Discard, "", 0)}
	fmt.Println("Garden Birds viewer service ready")
	log.Fatal(srv.ListenAndServe())
}
