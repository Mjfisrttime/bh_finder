# streamlit_app.py
import streamlit as st
import pandas as pd
import numpy as np
import matplotlib.pyplot as plt

from sklearn.model_selection import train_test_split
from sklearn.preprocessing import StandardScaler
from sklearn.linear_model import SGDRegressor
from sklearn.metrics import mean_squared_error

st.set_page_config(page_title="BH Finder AI Visualizer", layout="wide")

st.title("🏠 BH FINDER – AI Pricing Model Visualizer")
st.markdown("**Linear Regression + Gradient Descent (Demo Visualization)**")

# ===============================
# 1. Upload CSV
# ===============================
uploaded_file = st.file_uploader("Upload training_data CSV", type=["csv"])

if uploaded_file is None:
    st.info("⬆️ Upload a CSV file to begin")
    st.stop()

df = pd.read_csv(uploaded_file)

st.success(f"Loaded {len(df)} training samples")

# ===============================
# 2. Dataset Preview
# ===============================
st.subheader("📄 Training Data Preview")
st.dataframe(df.head(10))

# ===============================
# 3. Filters
# ===============================
city = st.selectbox("Select City", df["city"].unique())
tier = st.selectbox("Select Tier", df["tier"].unique())

filtered = df[(df["city"] == city) & (df["tier"] == tier)]

st.write(f"Samples for **{city} – {tier}**: {len(filtered)}")

if len(filtered) < 10:
    st.warning("⚠️ Not enough data for reliable training (min 10 recommended)")

# ===============================
# 4. Tier Distribution Plot
# ===============================
st.subheader("📊 Tier Distribution")

tier_counts = df["tier"].value_counts()

fig, ax = plt.subplots()
tier_counts.plot(kind="bar", ax=ax)
ax.set_ylabel("Number of Samples")
ax.set_xlabel("Tier")

st.pyplot(fig)

# ===============================
# 5. Prepare Features
# ===============================
features = ["budget", "wifi", "ac", "bathroom", "kitchen", "parking"]
X = filtered[features]
y = filtered["final_price"]

scaler = StandardScaler()
X_scaled = scaler.fit_transform(X)

X_train, X_test, y_train, y_test = train_test_split(
    X_scaled, y, test_size=0.2, random_state=42
)

# ===============================
# 6. Train Linear Regression (SGD)
# ===============================
st.subheader("🤖 Linear Regression Training")

model = SGDRegressor(
    max_iter=1,
    learning_rate="constant",
    eta0=0.01,
    warm_start=True,
    random_state=42
)

losses = []
epochs = 50

for i in range(epochs):
    model.fit(X_train, y_train)
    preds = model.predict(X_train)
    mse = mean_squared_error(y_train, preds)
    losses.append(mse)

st.success("Model training completed")

# ===============================
# 7. Gradient Descent Loss Plot
# ===============================
st.subheader("📉 Gradient Descent Convergence")

fig2, ax2 = plt.subplots()
ax2.plot(range(1, epochs + 1), losses)
ax2.set_xlabel("Epoch")
ax2.set_ylabel("Mean Squared Error")
ax2.set_title("Loss vs Epoch")

st.pyplot(fig2)

# ===============================
# 8. Prediction Validation
# ===============================
st.subheader("🎯 Predicted vs Actual Prices")

test_preds = model.predict(X_test)

fig3, ax3 = plt.subplots()
ax3.scatter(y_test, test_preds)
ax3.plot([y_test.min(), y_test.max()], [y_test.min(), y_test.max()], "--")
ax3.set_xlabel("Actual Price")
ax3.set_ylabel("Predicted Price")

st.pyplot(fig3)

mse_test = mean_squared_error(y_test, test_preds)
st.metric("Test MSE", round(mse_test, 2))

# ===============================
# 9. Learned Weights
# ===============================
st.subheader("⚙️ Learned Model Weights")

weights = pd.DataFrame({
    "Feature": features,
    "Weight": model.coef_
})

st.dataframe(weights)

st.markdown("""
**Interpretation:**
- Positive weight → increases predicted price
- Negative weight → decreases predicted price
- Bias = base room price
""")

st.code(f"Bias (Intercept): {round(model.intercept_[0], 2)}")
