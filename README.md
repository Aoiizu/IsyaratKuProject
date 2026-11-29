# IsyaratKu

An Android app that reads **BISINDO** (Indonesian Sign Language) alphabet signs through the phone camera. Show a hand sign to the camera and the app tells you which letter (A to Z) it is.

This is a course project for Pengolahan Citra dan Visi Komputer (computer vision).

## Status

| Part | State |
|---|---|
| Recognition model (MediaPipe hand landmarks + SVM) | Trained and tested |
| Flutter app: navigation, home, learn, history screens | Done |
| Flutter app: live camera screen | Done, runs in demo mode with made-up letters |
| Django backend that runs the model | Planned |
| Word builder, text-to-speech, quiz, saved history | Planned |

## How it works

1. The app takes a camera frame about every 0.8 seconds while the Scan tab is open.
2. The frame is sent to a Django server (planned).
3. The server finds the hand with MediaPipe, turns it into 150 numbers (landmark positions, fingertip distances, position of the second hand), and an SVM classifies them into one of 26 letters.
4. The server returns the letter and a confidence score. The app shows the letter once the last 3 results agree, so it does not flicker.

## Model results

Trained on the Kaggle dataset [Indonesian Sign Language - BISINDO](https://www.kaggle.com/datasets/agungmrf/indonesian-sign-language-bisindo) (11,470 images, 26 classes), with an 80/20 train/test split.

| Model | Accuracy when a hand is found | Accuracy counting missed hands as errors |
|---|---|---|
| SVM (RBF), used in the app | 98.0% | 80.6% |
| Random Forest | 97.6% | 80.3% |
| KNN | 96.6% | 79.4% |
| HOG + SVM (baseline, no hand detection) | 92.5% | 92.5% |

MediaPipe found no hand in 17.5% of the images, which is why the second column is lower. The test set is a random split of one dataset, so real-world accuracy may be lower. The model was trained in Google Colab (the notebooks are not in this repo).

## Team

- Alif Ahnaf Hendrawan
- Bima Arya Prasetyo
